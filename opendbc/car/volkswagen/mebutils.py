from opendbc.car.common.conversions import Conversions as CV

# MEB cluster ACC_19.ACC_Tempolimit encoding (ascending): (raw value, km/h); 31 is "end of limit"
_ACC_TEMPOLIMIT_KPH = (
  (1, 5), (2, 7), (3, 10), (4, 15), (5, 20), (6, 25), (7, 30), (8, 35),
  (9, 40), (10, 45), (11, 50), (12, 55), (13, 60), (14, 65), (15, 70),
  (16, 75), (17, 80), (18, 85), (19, 90), (20, 95), (21, 100), (22, 110),
  (23, 120), (24, 130), (25, 140), (26, 150), (27, 160), (28, 200), (30, 250),
)


def map_speed_to_acc_tempolimit(v_ms: float) -> int:
  """The highest ACC_Tempolimit sign at or under the speed (m/s), 0 no sign."""
  v_kph = int(round(v_ms * CV.MS_TO_KPH))
  acc_value = 0
  for val, limit in _ACC_TEMPOLIMIT_KPH:
    if v_kph >= limit:
      acc_value = val
    else:
      break
  return acc_value


# hudControl.naviEventType (car.capnp)
NAVI_EVENT_NONE, NAVI_EVENT_CURVE, NAVI_EVENT_TURN, NAVI_EVENT_FORK, NAVI_EVENT_ROUNDABOUT, NAVI_EVENT_BOTTLENECK = 0, 1, 2, 3, 4, 5
NAVI_EVENT_ROAD_LIMIT = 8

ACC_HUD_ACTIVE = 3
ACC_HUD_OVERRIDE = 4

BANNER_FRAMES = 20     # x ACC_HUD_STEP (6 frames, ~16 Hz) = ~1.2 s big banner before the small icon
LEAD_DEBOUNCE = 32     # ~2 s the lead/road limit owner of the speed must hold before the icon follows it


class MebClusterEvents:
  """ACC_19 cluster events from hudControl, as carrotpilot shows them on the ID.4 (car scans of the MK1 cluster).

  Order: speed camera > curve > intersection > exit > roundabout > bottleneck, else the road speed limit.
  A navigation event (6-15) shows the big banner for ~1.2 s when it appears, then the small Lead_Brightness icon
  (icon N = picture of event N+1, curves mirrored: banner 7 right / 8 left <-> icon 7 right / 6 left).
  The road limit shows the sign "detected" banner (5) only when the limit changes, then the km/h icon (4) unless the
  lead sets the speed (lead highlight instead, debounced ~2 s so it doesn't flicker in traffic).
  """

  def __init__(self):
    self.navi_event_last = 0
    self.navi_banner_frames = 0
    self.road_limit_last = 0
    self.road_banner_frames = 0
    self.lead_limit_disp = False
    self.lead_limit_cnt = 0

  def update(self, hud_control, acc_hud_status: int, esp_hold: bool) -> tuple[int, float, int, int]:
    """Once per ACC_19 frame: ACC_Events, sign speed limit (m/s, 0 none), ACC_Event_Wunschgeschw (km/h), status icon."""
    acc_event = 3 if esp_hold and acc_hud_status == ACC_HUD_ACTIVE else 0  # ACC ready to start
    speed_limit = 0.
    event_speed_kph = 0
    event_type = hud_control.naviEventType
    event_speed = hud_control.naviEventSpeed

    if acc_hud_status in (ACC_HUD_ACTIVE, ACC_HUD_OVERRIDE):
      if hud_control.naviSpeedLimit > 0:  # speed camera / section limit: sign + "ahead"
        speed_limit = hud_control.naviSpeedLimit * CV.KPH_TO_MS
        acc_event = 4
      elif event_type == NAVI_EVENT_CURVE and event_speed != 0:
        acc_event = 7 if event_speed > 0 else 8  # + right, - left
        event_speed_kph = abs(event_speed)
      elif event_type == NAVI_EVENT_TURN and event_speed > 0:
        acc_event = 9
        event_speed_kph = event_speed
      elif event_type == NAVI_EVENT_FORK and event_speed > 0:
        acc_event = 11
        event_speed_kph = event_speed
      elif event_type == NAVI_EVENT_ROUNDABOUT:
        acc_event = 10
        event_speed_kph = max(event_speed, 0)
      elif event_type == NAVI_EVENT_BOTTLENECK:
        acc_event = 13

    status_icon = 0
    if acc_event >= 6:
      if acc_event != self.navi_event_last:
        self.navi_banner_frames = BANNER_FRAMES
      self.navi_event_last = acc_event
      if self.navi_banner_frames > 0:
        self.navi_banner_frames -= 1
      else:
        status_icon = {7: 7, 8: 6}.get(acc_event, acc_event - 1)
        acc_event = 0
        event_speed_kph = 0
    else:
      self.navi_event_last = 0
      self.navi_banner_frames = 0
      if hud_control.leadLimiting != self.lead_limit_disp:
        self.lead_limit_cnt += 1
        if self.lead_limit_cnt >= LEAD_DEBOUNCE:
          self.lead_limit_disp = hud_control.leadLimiting
          self.lead_limit_cnt = 0
      else:
        self.lead_limit_cnt = 0

      if acc_event == 0 and acc_hud_status in (ACC_HUD_ACTIVE, ACC_HUD_OVERRIDE) and event_type == NAVI_EVENT_ROAD_LIMIT:
        road_limit_kph = abs(event_speed)
        if road_limit_kph != self.road_limit_last:
          self.road_banner_frames = BANNER_FRAMES
        self.road_limit_last = road_limit_kph
        if self.road_banner_frames > 0 and road_limit_kph > 0:
          self.road_banner_frames -= 1
          acc_event = 5  # sign + "detected"
          speed_limit = road_limit_kph * CV.KPH_TO_MS
        elif not self.lead_limit_disp:
          status_icon = 4  # km/h badge
      else:
        self.road_banner_frames = 0

    return acc_event, speed_limit, event_speed_kph, status_icon
