from types import SimpleNamespace

from opendbc.car import structs
from opendbc.car.volkswagen import mebcan
from opendbc.car.volkswagen.values import CAR, CarControllerParams
from opendbc.car.volkswagen.interface import CarInterface

LongCtrlState = structs.CarControl.Actuators.LongControlState


def make_cs(v_ego=0., esp_hold=False, gas=False, faulted=False, inhibit=False):
  out = SimpleNamespace(vEgo=v_ego, gasPressed=gas, accFaulted=faulted, cruiseState=SimpleNamespace(available=True))
  return SimpleNamespace(out=out, esp_hold_confirmation=esp_hold, long_control_inhibit=inhibit)


def make_cc(enabled=True, lcs=LongCtrlState.pid, override=False):
  return SimpleNamespace(enabled=enabled, actuators=SimpleNamespace(longControlState=lcs),
                         cruiseControl=SimpleNamespace(override=override))


class TestMebLong:
  def setup_method(self):
    CP = CarInterface.get_non_essential_params(CAR.VOLKSWAGEN_ID4_MK1)
    self.CCP = CarControllerParams(CP)
    self.sm = mebcan.MebLongStateMachine(CP, self.CCP)

  def test_hold_then_release(self):
    # held at a stop
    accel, status, hold, stopping, starting = self.sm.update(make_cs(esp_hold=True), make_cc(lcs=LongCtrlState.stopping), -0.5)
    assert hold == mebcan.ACC_HMS_HOLD and stopping and not starting
    assert accel == self.CCP.ACCEL_INACTIVE and status == mebcan.ACC_CTRL_ACTIVE

    # tiny accel doesn't unlatch the hold
    _, _, hold, _, starting = self.sm.update(make_cs(esp_hold=True), make_cc(), 0.1)
    assert hold == mebcan.ACC_HMS_HOLD and not starting

    # the planner wants to go: drive-off, sustained after the car drops its hold confirmation
    _, _, hold, _, starting = self.sm.update(make_cs(esp_hold=True), make_cc(), 0.8)
    assert hold == mebcan.ACC_HMS_RELEASE and starting
    _, _, hold, _, starting = self.sm.update(make_cs(v_ego=0.1), make_cc(), 0.8)
    assert hold == mebcan.ACC_HMS_RELEASE and starting

    # moving: the release goes through the ramp up to HOLD_RELEASE_SPEED
    _, _, hold, _, starting = self.sm.update(make_cs(v_ego=0.5), make_cc(), 0.8)
    assert hold == mebcan.ACC_HMS_RAMP_RELEASE and not starting
    _, _, hold, _, _ = self.sm.update(make_cs(v_ego=self.CCP.HOLD_RELEASE_SPEED + 0.1), make_cc(), 0.8)
    assert hold == mebcan.ACC_HMS_NO_REQUEST

  def test_no_drive_off_while_inhibited(self):
    _, _, hold, _, starting = self.sm.update(make_cs(esp_hold=True, inhibit=True), make_cc(), 0.8)
    assert hold == mebcan.ACC_HMS_HOLD and not starting

  def test_disengage_ramp(self):
    self.sm.update(make_cs(esp_hold=True), make_cc(lcs=LongCtrlState.stopping), -0.5)
    holds = [self.sm.update(make_cs(esp_hold=True), make_cc(enabled=False, lcs=LongCtrlState.off), 0.)[2] for _ in range(7)]
    assert holds[:mebcan.MebLongStateMachine.RAMP_FRAMES - 1] == [mebcan.ACC_HMS_RAMP_RELEASE] * (mebcan.MebLongStateMachine.RAMP_FRAMES - 1)
    assert holds[-1] == mebcan.ACC_HMS_NO_REQUEST
    accel, status, _, _, starting = self.sm.update(make_cs(), make_cc(enabled=False, lcs=LongCtrlState.off), 0.)
    assert accel == self.CCP.ACCEL_INACTIVE and status == mebcan.ACC_CTRL_ENABLED and not starting

  def test_override(self):
    accel, status, hold, _, _ = self.sm.update(make_cs(v_ego=10., gas=True), make_cc(), 1.0)
    assert accel == self.CCP.ACCEL_OVERRIDE and status == mebcan.ACC_CTRL_OVERRIDE and hold == mebcan.ACC_HMS_RAMP_RELEASE
    for _ in range(5):
      _, _, hold, _, _ = self.sm.update(make_cs(v_ego=10., gas=True), make_cc(), 1.0)
    assert hold == mebcan.ACC_HMS_NO_REQUEST
