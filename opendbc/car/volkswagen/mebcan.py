from opendbc.car import structs
from opendbc.car.common.conversions import Conversions as CV
from opendbc.car.volkswagen.mebutils import map_speed_to_acc_tempolimit
from opendbc.car.volkswagen.values import VolkswagenFlags

LongCtrlState = structs.CarControl.Actuators.LongControlState


def create_steering_control(packer, bus, apply_curvature, lkas_enabled, power=0):
  values = {
    "Curvature": abs(apply_curvature),  # in rad/m
    "Curvature_VZ": 1 if apply_curvature > 0 and lkas_enabled else 0,
    "Power": power if lkas_enabled else 0,
    "RequestStatus": 4 if lkas_enabled else 2,
    "HighSendRate": lkas_enabled,
  }
  return packer.make_can_msg("HCA_03", bus, values)


def create_eps_update(packer, bus, eps_stock_values, ea_simulated_torque):
  values = {s: eps_stock_values[s] for s in [
    "COUNTER",                     # Sync counter value to EPS output
    "EPS_Lenkungstyp",             # EPS rack type
    "EPS_Berechneter_LW",          # Absolute raw steering angle
    "EPS_VZ_BLW",                  # Raw steering angle sign
    "EPS_HCA_Status",              # EPS HCA control status
  ]}

  values.update({
    # Absolute driver torque input and sign, with EA inactivity mitigation
    "EPS_Lenkmoment": abs(ea_simulated_torque),
    "EPS_VZ_Lenkmoment": 1 if ea_simulated_torque < 0 else 0,
  })

  return packer.make_can_msg("LH_EPS_03", bus, values)


def create_lka_hud_control(packer, bus, ldw_stock_values, lat_active, steering_pressed, hud_alert, hud_control, sound_alert=False):
  display_mode = 1 if lat_active else 0  # travel assist style showing yellow lanes when op is active

  values = {}
  if len(ldw_stock_values):
    values = {s: ldw_stock_values[s] for s in [
      "LDW_SW_Warnung_links",   # Blind spot in warning mode on left side due to lane departure
      "LDW_SW_Warnung_rechts",  # Blind spot in warning mode on right side due to lane departure
      "LDW_Seite_DLCTLC",       # Direction of most likely lane departure (left or right)
      "LDW_DLC",                # Lane departure, distance to line crossing
      "LDW_TLC",                # Lane departure, time to line crossing
    ]}

  values.update({
    "LDW_Gong": sound_alert,
    "LDW_Status_LED_gelb": 1 if lat_active and steering_pressed else 0,
    "LDW_Status_LED_gruen": 1 if lat_active and not steering_pressed else 0,
    "LDW_Lernmodus_links": 3 + display_mode if hud_control.leftLaneDepart else 1 + hud_control.leftLaneVisible + display_mode,
    "LDW_Lernmodus_rechts": 3 + display_mode if hud_control.rightLaneDepart else 1 + hud_control.rightLaneVisible + display_mode,
    "LDW_Texte": hud_alert,
  })
  return packer.make_can_msg("LDW_02", bus, values)


ACC_HUD_ERROR    = 6
ACC_HUD_OVERRIDE = 4
ACC_HUD_ACTIVE   = 3
ACC_HUD_ENABLED  = 2
ACC_HUD_DISABLED = 0


ACC_CTRL_ERROR    = 6
ACC_CTRL_OVERRIDE = 4
ACC_CTRL_ACTIVE   = 3
ACC_CTRL_ENABLED  = 2
ACC_CTRL_DISABLED = 0

ACC_HMS_RAMP_RELEASE = 5  # LOESEN_UEBER_RAMPE
ACC_HMS_RELEASE      = 4  # ANFAHREN
ACC_HMS_HOLD         = 1  # HALTEN
ACC_HMS_NO_REQUEST   = 0  # KEINE_ANFORDERUNG


class MebLongStateMachine:
  """MEB longitudinal hold/release handling as carrotpilot runs it on the ID.4 (ported from infiniteCable2/opendbc).

  Differences to the comma state machine it replaces:
  * hold confirmation is ESC_50.Motion_State == 3 on MK1 (carstate), so the release starts when the car really stopped
  * a release from a hold is requested (ACC_Anfahren + ANFAHREN) as soon as the planner wants >= 0.2 m/s^2 in pid, and the
    request is sustained up to HOLD_RELEASE_MAX_STEPS until the car moves, so a creep stop behind a lead never gets stuck
  * never a drive-off while VMM_02.Long_Control_Inhibit (after a hard driver brake at low speed), it faults TSK
  * LOESEN_UEBER_RAMPE for 100 ms at the start of a driver override and after disengaging or faulting, and from a hold up to
    HOLD_RELEASE_SPEED, as HALTEN/ANFAHREN -> KEINE_ANFORDERUNG faults the car into park
  """
  RAMP_FRAMES = 5  # 5 x ACC_CONTROL_STEP (2) = 100 ms

  def __init__(self, CP, CCP):
    self.CP = CP
    self.CCP = CCP

    self.hold_release_frames = 0
    self.long_override_counter = 0
    self.long_disabled_counter = 0

    self.prev_acc_hold_type = ACC_HMS_NO_REQUEST
    self.acc_status = ACC_CTRL_DISABLED  # last acc status, read by HUD msg
    self.long_override = False  # last override state, read by HUD msg

  def update(self, CS, CC, accel) -> tuple[float, int, int, bool, bool]:
    """accel, ACC_Status_ACC, ACC_Anforderung_HMS, stopping, starting (ACC_Anfahren)"""
    lcs = CC.actuators.longControlState
    stopping = lcs == LongCtrlState.stopping
    esp_hold = CS.esp_hold_confirmation
    long_control_inhibit = CS.long_control_inhibit
    accel = accel if CC.enabled else 0.

    # The car latches its own hold at a stop, also after creeping to a stop behind a lead in pid. Request the drive-off
    # whenever openpilot wants to accelerate out of the hold; only above 0.2 m/s^2 so tiny accel values can't unlatch it
    # and roll back on a hill.
    begin_release = lcs == LongCtrlState.pid and esp_hold and accel >= 0.2 and not long_control_inhibit

    # keep requesting the release until the car really moves; esp_hold drops as soon as the car acknowledges it
    if begin_release:
      self.hold_release_frames = self.CCP.HOLD_RELEASE_MAX_STEPS
    elif self.hold_release_frames > 0:
      self.hold_release_frames -= 1
    if not CC.enabled or stopping or accel <= 0. or CS.out.vEgo > self.CCP.HOLD_RELEASE_DONE_SPEED:
      self.hold_release_frames = 0
    starting = self.hold_release_frames > 0 and not long_control_inhibit

    # override / disable ramps against the EPB error at low speed
    long_override = CC.cruiseControl.override or CS.out.gasPressed
    self.long_override_counter = min(self.long_override_counter + 1, self.RAMP_FRAMES) if long_override else 0
    long_override_begin = long_override and self.long_override_counter < self.RAMP_FRAMES
    long_inactive = not CC.enabled or CS.out.accFaulted
    self.long_disabled_counter = min(self.long_disabled_counter + 1, self.RAMP_FRAMES) if long_inactive else 0
    long_disabling = long_inactive and self.long_disabled_counter < self.RAMP_FRAMES

    acc_status = acc_control_value(CS.out.cruiseState.available, CS.out.accFaulted, CC.enabled, long_override)
    releasing = (self.prev_acc_hold_type in (ACC_HMS_HOLD, ACC_HMS_RELEASE, ACC_HMS_RAMP_RELEASE) and
                 CS.out.vEgo < self.CCP.HOLD_RELEASE_SPEED)
    acc_hold_type = get_acc_hold_type(CS.out.accFaulted, CC.enabled, starting, stopping, esp_hold, long_override,
                                      long_override_begin, long_disabling, releasing)

    full_stop = stopping and esp_hold
    if CC.enabled:
      if long_override:
        accel = self.CCP.ACCEL_OVERRIDE  # the car expects a non-inactive accel while overriding
      elif full_stop:
        accel = self.CCP.ACCEL_INACTIVE  # newer gen errors on a non-neutral value at full stop
    else:
      accel = self.CCP.ACCEL_INACTIVE

    self.prev_acc_hold_type = acc_hold_type
    self.acc_status = acc_status
    self.long_override = long_override
    return accel, acc_status, acc_hold_type, stopping, starting


def acc_control_value(main_switch_on, acc_faulted, long_active, override):
  if acc_faulted:
    return ACC_CTRL_ERROR
  elif long_active:
    return ACC_CTRL_OVERRIDE if override else ACC_CTRL_ACTIVE
  elif main_switch_on:
    return ACC_CTRL_ENABLED
  return ACC_CTRL_DISABLED


def get_acc_hold_type(acc_faulted, long_active, starting, stopping, esp_hold, override, override_begin, long_disabling,
                      releasing):
  # releasing: HALTEN/ANFAHREN/LOESEN_UEBER_RAMPE was sent last and the car is still slow; going straight to
  # KEINE_ANFORDERUNG faults the car into park, so LOESEN_UEBER_RAMPE comes in between. A fault takes the disable ramp too.
  if acc_faulted or not long_active:
    return ACC_HMS_RAMP_RELEASE if long_disabling else ACC_HMS_NO_REQUEST
  elif override:
    return ACC_HMS_RAMP_RELEASE if override_begin else ACC_HMS_NO_REQUEST
  elif starting:
    return ACC_HMS_RELEASE
  elif stopping or esp_hold:
    return ACC_HMS_HOLD
  elif releasing:
    return ACC_HMS_RAMP_RELEASE
  return ACC_HMS_NO_REQUEST


def create_acc_accel_control(packer, bus, CP, CCP, acc_type, acc_enabled, accel, acc_status, acc_hold_type,
                             stopping, starting, esp_hold, speed, travel_assist_available):
  # active longitudinal control disables one pedal driving (regen mode) while using overriding mechanism
  # error mitigation when stopping or stopped (carrot / infiniteCable2, verified on the ID.4):
  # - jerk and control limit values are inactive while held without a start request
  # - inactive accel at a full stop (set in MebLongStateMachine), the hold manager holds the car
  # - the stopping command only while stopping and the ESP is not in standstill yet
  commands = []

  # ACC_Anhalteweg: when stopping: MEB: values <> 0 the car can execute a hard brake probably if target is too close
  terminal_rollout = 0

  full_stop_no_start = esp_hold and not starting
  actually_stopping = stopping and not esp_hold
  regulating = acc_status in (ACC_CTRL_ACTIVE, ACC_CTRL_OVERRIDE) and not full_stop_no_start

  values = {
    "ACC_Typ":                    acc_type,
    "ACC_Status_ACC":             acc_status,
    "ACC_StartStopp_Info":        acc_enabled,
    "ACC_Sollbeschleunigung_02":  accel,
    "ACC_zul_Regelabw_unten":     0,
    "ACC_zul_Regelabw_oben":      0,
    "ACC_neg_Sollbeschl_Grad_02": CCP.JERK_LIMIT if regulating else 0,
    "ACC_pos_Sollbeschl_Grad_02": CCP.JERK_LIMIT if regulating else 0,
    "ACC_Anfahren":               1 if starting else 0,
    "ACC_Anhalten":               1 if actually_stopping else 0,
    "ACC_Anhalteweg":             terminal_rollout if actually_stopping else 20.46,
    "ACC_Anforderung_HMS":        acc_hold_type,
    "ACC_AKTIV_regelt":           1 if acc_status == ACC_CTRL_ACTIVE else 0,
    "Speed":                      speed,
    "SET_ME_0XFE":                0xFE,
    "SET_ME_0X1":                 0x1,
    "SET_ME_0X9":                 0x9,
  }

  if CP.flags & VolkswagenFlags.MEB_GEN2:
    values["SET_ME_0x2FE"] = 0x2FE

  commands.append(packer.make_can_msg("ACC_18", bus, values))

  if travel_assist_available:
    # satisfy car to prevent errors when pressing Travel Assist Button
    values_ta = {
       "Travel_Assist_Status":    4 if acc_enabled else 2,
       "Travel_Assist_Request":   0,
       "Travel_Assist_Available": 1,
    }

    commands.append(packer.make_can_msg("TA_01", bus, values_ta))

  return commands


def acc_hud_event(acc_hud_control, esp_hold):
  """ACC_Events without navigation: 3 'ACC ready to start' when held at a standstill while active, else 0."""
  return 3 if esp_hold and acc_hud_control == ACC_HUD_ACTIVE else 0


def get_desired_gap(distance_bars, desired_gap, current_gap_signal):
  return desired_gap if distance_bars == current_gap_signal else 0


def create_acc_hud_control(packer, bus, acc_status, set_speed, lead_visible, distance_bars, show_distance_bars, distance, fcw_alert,
                           desired_gap=0., acc_event=0, speed_limit=0., event_speed_kph=0, status_icon=0):
  # carrot MEB cluster (ID.4 car scans): ACC_Events 3 ready to start / 4 sign "ahead" / 5 sign "detected" / 6-8 curve /
  # 9 intersection / 10 roundabout / 11 exit / 12 traffic jam / 13 bottleneck / 14 downhill / 15 uphill.
  # Lead_Brightness 3 lights the lead, 4-14 is the small status icon with the picture of event 5-15.
  active = acc_status in (ACC_HUD_ACTIVE, ACC_HUD_OVERRIDE)
  values = {
    "ACC_Status_ACC":                acc_status,
    "ACC_Tempolimit":                map_speed_to_acc_tempolimit(speed_limit) if active else 0,
    "ACC_Wunschgeschw_02":           set_speed if set_speed < 250 else 327.36,
    "ACC_Gesetzte_Zeitluecke":       distance_bars, # 5 distance bars available (3 are used by OP)
    "ACC_Display_Prio":              0 if fcw_alert and active else 1, # probably keeping warning in front
    "ACC_Optischer_Fahrerhinweis":   1 if fcw_alert and active else 0, # enables optical warning
    "ACC_Akustischer_Fahrerhinweis": 3 if fcw_alert and active else 0, # enables sound warning
    "ACC_Texte_Zusatzanz_02":        11 if fcw_alert and active else 0, # type of warning: Break!
    "ACC_Abstandsindex_02":          569, # seems to be default for MEB but is not static in every case
    "ACC_EGO_Fahrzeug":              2 if fcw_alert and active else
                                     (1 if acc_status == ACC_HUD_ACTIVE else 0), # red car warn symbol for fcw
    "Lead_Type_Detected":            1 if lead_visible else 0, # object should be displayed
    "Lead_Type":                     3 if lead_visible else 0, # displaying a car
    "Lead_Distance":                 distance if lead_visible else 0, # hud distance of object
    "ACC_Enabled":                   1 if active else 0,
    "ACC_Standby_Override":          1 if acc_status != ACC_HUD_ACTIVE else 0,
    "Street_Color":                  1 if active else 0, # light grey (1) or dark (0) street
    "Lead_Brightness":               status_icon if status_icon > 0 else (3 if acc_status == ACC_HUD_ACTIVE else 0),
    "ACC_Events":                    acc_event,
    # the target speed of a curve / intersection / exit event, the sign speed otherwise (0 none)
    "ACC_Event_Wunschgeschw":        event_speed_kph if event_speed_kph > 0 else speed_limit * CV.MS_TO_KPH,
    "Zeitluecke_1":                  get_desired_gap(distance_bars, desired_gap, 1), # desired distance to lead, bar 1
    "Zeitluecke_2":                  get_desired_gap(distance_bars, desired_gap, 2),
    "Zeitluecke_3":                  get_desired_gap(distance_bars, desired_gap, 3),
    "Zeitluecke_4":                  get_desired_gap(distance_bars, desired_gap, 4),
    "Zeitluecke_5":                  get_desired_gap(distance_bars, desired_gap, 5),
    "Zeitluecke_Farbe":              1 if acc_status in (ACC_HUD_ENABLED, ACC_HUD_ACTIVE, ACC_HUD_OVERRIDE) else 0, # yellow (1) or white (0) time gap
    "ACC_Anzeige_Zeitluecke":        show_distance_bars if acc_status != ACC_HUD_DISABLED else 0, # show distance bar selection
    "SET_ME_0X1":                    0x1,    # unknown
    "SET_ME_0X6A":                   0x6A,   # unknown
    "SET_ME_0XFFFF":                 0xFFFF, # unknown
    "SET_ME_0X7FFF":                 0x7FFF, # unknown
  }

  return packer.make_can_msg("ACC_19", bus, values)


EA_02_RELAYED = ("COUNTER", "EA_Texte", "ACF_Lampe_Hands_Off", "EA_Infotainment_Anf", "EA_Tueren_Anf", "EA_Innenraumlicht_Anf",
                 "zFAS_Warnblinken", "STP_Primaeranz", "EA_Bremslichtblinken", "EA_Blinken", "EA_Unknown")


def create_blinker_control(packer, bus, ea_hud_stock_values, ea_control_stock_values, left_blinker, right_blinker, hide_error):
  """Relay the Emergency Assist HUD (EA_02, carrot MEB / infiniteCable2): the stock frame as it is, with openpilot's turn
  signal while the stock one is off, and without the EA error text while openpilot steers and EA is not intervening."""
  values = {s: ea_hud_stock_values[s] for s in EA_02_RELAYED if s in ea_hud_stock_values}

  if ea_hud_stock_values["EA_Blinken"] == 0:
    values["EA_Blinken"] = 1 if left_blinker else (2 if right_blinker else 0)

  # EA_Funktionsstatus 0/1/7/8: off, init, errors; 3-6 is an active intervention, its text always stays
  if hide_error and ea_control_stock_values.get("EA_Funktionsstatus", 0) in (0, 1, 7, 8):
    values["EA_Texte"] = 0
    if "EA_Unknown" in values:
      values["EA_Unknown"] = 1

  return packer.make_can_msg("EA_02", bus, values)


def create_capacitive_wheel_touch(packer, bus, lat_active, klr_stock_values):
  values = {s: klr_stock_values[s] for s in [
    "COUNTER",
    "KLR_Touchintensitaet_1",
    "KLR_Touchintensitaet_2",
    "KLR_Touchintensitaet_3",
    "KLR_Touchauswertung",
  ]}

  if lat_active:
    values.update({
      "COUNTER": (klr_stock_values["COUNTER"] + 1) % 16,
      "KLR_Touchintensitaet_1": 80,
      "KLR_Touchintensitaet_2": 200,
      "KLR_Touchintensitaet_3": 10,
      "KLR_Touchauswertung": 10,
    })
  return packer.make_can_msg("KLR_01", bus, values)
