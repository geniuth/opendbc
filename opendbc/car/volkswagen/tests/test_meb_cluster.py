from types import SimpleNamespace

from opendbc.car.common.conversions import Conversions as CV
from opendbc.car.volkswagen import mebutils
from opendbc.car.volkswagen.mebutils import BANNER_FRAMES, LEAD_DEBOUNCE, MebClusterEvents, map_speed_to_acc_tempolimit

ACTIVE, ENABLED = 3, 2


def hud(limit=0, event=0, speed=0, lead_limiting=False):
  return SimpleNamespace(naviSpeedLimit=limit, naviEventType=event, naviEventSpeed=speed, leadLimiting=lead_limiting)


def test_tempolimit():
  assert map_speed_to_acc_tempolimit(0.) == 0
  assert map_speed_to_acc_tempolimit(50 * CV.KPH_TO_MS) == 11
  assert map_speed_to_acc_tempolimit(52 * CV.KPH_TO_MS) == 11
  assert map_speed_to_acc_tempolimit(110 * CV.KPH_TO_MS) == 22
  assert map_speed_to_acc_tempolimit(300 * CV.KPH_TO_MS) == 30


def test_camera_ahead_only_while_active():
  ev = MebClusterEvents()
  assert ev.update(hud(limit=60), ACTIVE, False) == (4, 60 * CV.KPH_TO_MS, 0, 0)
  assert ev.update(hud(limit=60), ENABLED, False) == (0, 0., 0, 0)


def test_ready_to_start():
  assert MebClusterEvents().update(hud(), ACTIVE, True)[0] == 3


def test_curve_banner_then_icon():
  ev = MebClusterEvents()
  for _ in range(BANNER_FRAMES):
    assert ev.update(hud(event=mebutils.NAVI_EVENT_CURVE, speed=-45), ACTIVE, False) == (8, 0., 45, 0)
  # left curve banner 8 -> icon 6, right banner 7 -> icon 7
  assert ev.update(hud(event=mebutils.NAVI_EVENT_CURVE, speed=-45), ACTIVE, False) == (0, 0., 0, 6)
  for _ in range(BANNER_FRAMES):
    assert ev.update(hud(event=mebutils.NAVI_EVENT_CURVE, speed=45), ACTIVE, False)[0] == 7
  assert ev.update(hud(event=mebutils.NAVI_EVENT_CURVE, speed=45), ACTIVE, False)[3] == 7
  # a turn: banner 9, icon 8
  for _ in range(BANNER_FRAMES):
    assert ev.update(hud(event=mebutils.NAVI_EVENT_TURN, speed=25), ACTIVE, False) == (9, 0., 25, 0)
  assert ev.update(hud(event=mebutils.NAVI_EVENT_TURN, speed=25), ACTIVE, False)[3] == 8


def test_road_limit_banner_on_change_then_badge():
  ev = MebClusterEvents()
  for _ in range(BANNER_FRAMES):
    assert ev.update(hud(event=mebutils.NAVI_EVENT_ROAD_LIMIT, speed=50), ACTIVE, False) == (5, 50 * CV.KPH_TO_MS, 0, 0)
  assert ev.update(hud(event=mebutils.NAVI_EVENT_ROAD_LIMIT, speed=50), ACTIVE, False) == (0, 0., 0, 4)
  # a short gap and the same limit again: no new banner
  ev.update(hud(), ACTIVE, False)
  assert ev.update(hud(event=mebutils.NAVI_EVENT_ROAD_LIMIT, speed=50), ACTIVE, False)[3] == 4
  # the lead sets the speed for ~2 s: the lead highlight instead of the badge
  for _ in range(LEAD_DEBOUNCE):
    ev.update(hud(event=mebutils.NAVI_EVENT_ROAD_LIMIT, speed=50, lead_limiting=True), ACTIVE, False)
  assert ev.update(hud(event=mebutils.NAVI_EVENT_ROAD_LIMIT, speed=50, lead_limiting=True), ACTIVE, False)[3] == 0
