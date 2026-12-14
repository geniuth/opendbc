using Cxx = import "/include/c++.capnp";
$Cxx.namespace("cereal");

@0x8e2af1e708af8b8d;

# ******* events causing controls state machine transition *******

# IMPORTANT: This struct is to not be modified so old logs can be parsed
struct OnroadEventDEPRECATED @0x9b1657f34caf3ad3 {
  name @0 :EventName;

  # event types
  enable @1 :Bool;
  noEntry @2 :Bool;
  warning @3 :Bool;   # alerts presented only when  enabled or soft disabling
  userDisable @4 :Bool;
  softDisable @5 :Bool;
  immediateDisable @6 :Bool;
  preEnable @7 :Bool;
  permanent @8 :Bool; # alerts presented regardless of openpilot state
  overrideLateral @10 :Bool;
  overrideLongitudinal @9 :Bool;

  enum EventName @0xbaa8c5d505f727de {
    canError @0;
    steerUnavailable @1;
    wrongGear @4;
    doorOpen @5;
    seatbeltNotLatched @6;
    espDisabled @7;
    wrongCarMode @8;
    steerTempUnavailable @9;
    reverseGear @10;
    buttonCancel @11;
    buttonEnable @12;
    pedalPressed @13;  # exits active state
    preEnableStandstill @73;  # added during pre-enable state with brake
    gasPressedOverride @108;  # added when user is pressing gas with no disengage on gas
    steerOverride @114;
    cruiseDisabled @14;
    speedTooLow @17;
    outOfSpace @18;
    overheat @19;
    calibrationIncomplete @20;
    calibrationInvalid @21;
    calibrationRecalibrating @117;
    controlsMismatch @22;
    pcmEnable @23;
    pcmDisable @24;
    radarFault @26;
    brakeHold @28;
    parkBrake @29;
    manualRestart @30;
    joystickDebug @34;
    longitudinalManeuver @124;
    steerTempUnavailableSilent @35;
    resumeRequired @36;
    preDriverDistracted @37;
    promptDriverDistracted @38;
    driverDistracted @39;
    preDriverUnresponsive @43;
    promptDriverUnresponsive @44;
    driverUnresponsive @45;
    belowSteerSpeed @46;
    lowBattery @48;
    accFaulted @51;
    sensorDataInvalid @52;
    commIssue @53;
    commIssueAvgFreq @109;
    tooDistracted @54;
    posenetInvalid @55;
    preLaneChangeLeft @57;
    preLaneChangeRight @58;
    laneChange @59;
    lowMemory @63;
    stockAeb @64;
    ldw @65;
    carUnrecognized @66;
    invalidLkasSetting @69;
    speedTooHigh @70;
    laneChangeBlocked @71;
    relayMalfunction @72;
    stockFcw @74;
    startup @75;
    startupNoCar @76;
    startupNoControl @77;
    startupNoSecOcKey @125;
    startupMaster @78;
    fcw @79;
    steerSaturated @80;
    belowEngageSpeed @84;
    noGps @85;
    wrongCruiseMode @87;
    modeldLagging @89;
    deviceFalling @90;
    fanMalfunction @91;
    cameraMalfunction @92;
    cameraFrameRate @110;
    processNotRunning @95;
    dashcamMode @96;
    selfdriveInitializing @98;
    usbError @99;
    cruiseMismatch @106;
    canBusMissing @111;
    selfdrivedLagging @112;
    resumeBlocked @113;
    steerTimeLimit @115;
    vehicleSensorsInvalid @116;
    locationdTemporaryError @103;
    locationdPermanentError @118;
    paramsdTemporaryError @50;
    paramsdPermanentError @119;
    actuatorsApiUnavailable @120;
    espActive @121;
    personalityChanged @122;
    aeb @123;

    radarCanErrorDEPRECATED @15;
    communityFeatureDisallowedDEPRECATED @62;
    radarCommIssueDEPRECATED @67;
    driverMonitorLowAccDEPRECATED @68;
    gasUnavailableDEPRECATED @3;
    dataNeededDEPRECATED @16;
    modelCommIssueDEPRECATED @27;
    ipasOverrideDEPRECATED @33;
    geofenceDEPRECATED @40;
    driverMonitorOnDEPRECATED @41;
    driverMonitorOffDEPRECATED @42;
    calibrationProgressDEPRECATED @47;
    invalidGiraffeHondaDEPRECATED @49;
    invalidGiraffeToyotaDEPRECATED @60;
    internetConnectivityNeededDEPRECATED @61;
    whitePandaUnsupportedDEPRECATED @81;
    commIssueWarningDEPRECATED @83;
    focusRecoverActiveDEPRECATED @86;
    neosUpdateRequiredDEPRECATED @88;
    modelLagWarningDEPRECATED @93;
    startupOneplusDEPRECATED @82;
    startupFuzzyFingerprintDEPRECATED @97;
    noTargetDEPRECATED @25;
    brakeUnavailableDEPRECATED @2;
    plannerErrorDEPRECATED @32;
    gpsMalfunctionDEPRECATED @94;
    roadCameraErrorDEPRECATED @100;
    driverCameraErrorDEPRECATED @101;
    wideRoadCameraErrorDEPRECATED @102;
    highCpuUsageDEPRECATED @105;
    startupNoFwDEPRECATED @104;
    lowSpeedLockoutDEPRECATED @31;
    lkasDisabledDEPRECATED @107;
    soundsUnavailableDEPRECATED @56;
  }
}

struct CarState {
  # CAN health
  canValid @26 :Bool;       # invalid counter/checksums
  canTimeout @40 :Bool;     # CAN bus dropped out
  canErrorCounter @48 :UInt32;

  # process meta
  cumLagMs @50 :Float32;

  # car speed
  vEgo @1 :Float32;            # best estimate of speed
  aEgo @16 :Float32;           # best estimate of aCAN cceleration
  vEgoRaw @17 :Float32;        # unfiltered speed from wheel speed sensors
  vEgoCluster @44 :Float32;    # best estimate of speed shown on car's instrument cluster, used for UI

  vCruise @53 :Float32;        # actual set speed
  vCruiseCluster @54 :Float32; # set speed to display in the UI

  yawRate @22 :Float32;     # best estimate of yaw rate
  standstill @18 :Bool;
  wheelSpeeds @2 :WheelSpeeds;

  gasPressed @4 :Bool;    # this is user pedal only

  brakePressed @6 :Bool;  # this is user pedal only
  regenBraking @45 :Bool; # this is user pedal only
  parkingBrake @39 :Bool;
  brakeHoldActive @38 :Bool;

  # steering wheel
  steeringAngleDeg @7 :Float32;
  steeringAngleOffsetDeg @37 :Float32; # Offset between sensors in case there multiple
  steeringRateDeg @15 :Float32;    # optional
  steeringTorque @8 :Float32;      # Native CAN units, only needed on cars where it's used for control
  steeringTorqueEps @27 :Float32;  # Native CAN units, only needed on cars where it's used for control
  steeringPressed @9 :Bool;        # is the user overring the steering wheel?
  steeringDisengage @58 :Bool;     # more force than steeringPressed, disengages for applicable brands
  steerFaultTemporary @35 :Bool;
  steerFaultPermanent @36 :Bool;

  invalidLkasSetting @55 :Bool;    # stock LKAS is incorrectly configured (i.e. on or off)
  stockAeb @30 :Bool;
  stockLkas @59 :Bool;
  stockFcw @31 :Bool;
  espDisabled @32 :Bool;
  accFaulted @42 :Bool;
  carFaultedNonCritical @47 :Bool;  # some ECU is faulted, but car remains controllable
  espActive @51 :Bool;
  vehicleSensorsInvalid @52 :Bool;  # invalid steering angle readings, etc.
  lowSpeedAlert @56 :Bool;  # lost steering control due to a dynamic min steering speed
  blockPcmEnable @60 :Bool;  # whether to allow PCM to enable this frame
  carNotReady @61 :Bool;  # car is transiently refusing engagement, used to prevent a fault if engaged

  # cruise state
  cruiseState @10 :CruiseState;

  # gear
  gearShifter @14 :GearShifter;

  # button presses
  buttonEvents @11 :List(ButtonEvent);
  buttonEnable @57 :Bool;  # user is requesting enable, usually one frame. set if pcmCruise=False
  leftBlinker @20 :Bool;
  rightBlinker @21 :Bool;
  genericToggle @23 :Bool;

  # lock info
  doorOpen @24 :Bool;           # ideally includes all doors
  seatbeltUnlatched @25 :Bool;  # driver seatbelt

  # blindspot sensors
  leftBlindspot @33 :Bool;  # Is there something blocking the left lane change
  rightBlindspot @34 :Bool; # Is there something blocking the right lane change
  blindspotFresh @62 :Bool; # KOVA: the blindspot frame arrived recently (false: no BSM or its frame stopped, values are stale)
  pcmCruiseGap @63 :UInt8; # KOVA: the car's own cruise gap level from the stock SCC frame (1 = closest), 0 = unknown or stock SCC off
  # KOVA kova_teslagapimpl_1211 (janpoo 12/11 21:56:37 'A'): a Tesla with vehicle CAN (Gen2, bus 1) reports its steering wheel
  # follow distance setting here (0x3F8), steps 1-7 (1 = closest), 0 before the first frame
  # KOVA kova_teslagapimpl_1211: 테슬라(Gen2·버스 1)는 핸들 버튼 차간 거리 단(0x3F8) 1~7, 첫 장 전 0
  sideCells @64 :SideCells; # KOVA: the stock camera's surrounding-vehicle cells (CAN-FD CCNC_0x162), read only, see SideCells
  # KOVA: TX frames panda rejected that were copies of stock frames (Hyundai CAN-FD angle steering: towards the car LFA 0x12A,
  # CCNC_0x161, navigation 0x4A3; towards the camera the MDPS mirror 0xEA, CRUISE_BUTTONS 0x1CF, navigation 0x4A3; with
  # CarParams.kovaFlags SPAS_BLINKER the turn signal frames SPAS1 0x165 / SPAS2 0x16A towards the car), counted
  # since the interface started. panda drops such a copy by design when its stock frame was
  # already forwarded; pandaStates.safetyTxBlocked counts them together with the steering frames.
  copyTxRejected @65 :UInt32;
  # KOVA: the driver's turn signal stalk (Hyundai CAN-FD BLINKER_STALKS 0x3C1 LEFT_BLINKER / RIGHT_BLINKER on the car bus,
  # also set for a one-touch tap), read on cars with CarParams.kovaFlags SPAS_BLINKER. blinkerStalkFresh: a frame arrived within
  # 0.5 s (false: no stalk frame, the stalk values are unknown). Unlike leftBlinker / rightBlinker (the lamps) this is the
  # driver's own hand on the stalk, also while openpilot lights the lamp (steering.auto_blinker).
  leftBlinkerStalk @66 :Bool;
  rightBlinkerStalk @67 :Bool;
  blinkerStalkFresh @68 :Bool;
  # KOVA kova_hillhold_fix_1201: the car rolls backward (Hyundai CAN-FD WHEEL_SPEEDS 0xA0 MOVING_BACKWARD / MOVING_BACKWARD2
  # set and neither forward bit; vEgo / vEgoRaw stay unsigned). Read on CAN-FD angle steering cars only, false otherwise.
  kovaRollingBackward @69 :Bool;
  # KOVA kova_holdrel_1202: the accelerator pedal depth [0.0, 1.0] for the standstill hold release (kovapilot
  # standstill_hold.py, janpoo 12/02 14:40 decision 1 B): Hyundai CAN-FD EV ACCELERATOR_PEDAL / 255, 0 where it is not read
  # (the old gas field is deprecated upstream and stays unused).
  kovaGasDepth @70 :Float32;

  trailerState @71 :TrailerState;

  enum TrailerState {
    unknown @0;
    disconnected @1;
    connected @2;
    staleConnected @3; # attachment was observed and disconnection has not been confirmed
  }

  # KOVA kova_teslasoftovimpl_1211 (janpoo 12/11 18:44:20 '3.A', '자동 차선 변경과 동작 충돌이 되지 않게'): openpilot steering
  # pauses for the driver - the Tesla Model Y HW4.5 (Gen2 layout, panda TeslaSafetyFlags.GEN2_STEER_PAUSE) from a hard steering
  # override (hands-on level 3, above 5 Nm) until hands-on < 3, EAC_AVAILABLE and |torque| < 0.5 Nm held 1.0 s (opendbc
  # car/tesla/carstate.py update_gen2_steer_pause), whether openpilot steers or not. selfdrived shows the alert after 3 s of it
  # while openpilot steers and modeld's lane change reads it (kovapilot AutoLaneChange). False on every other car.
  # KOVA kova_teslasoftovimpl_1211: 핸들 쉼(테슬라 HW4.5) — 화면 글(3초 넘음)·차선 변경이 읽음, 다른 차는 늘 거짓.
  kovaSteerPause @72 :Bool;
  # KOVA kova_teslaautocruiseimpl_1211 (janpoo 12/11 22:02:10 '크루즈와 조향이 모두 켜져있는 상태에서 핸들 버튼을 눌렀다면 같이
  # 해제'): the driver ended the stock cruise with the right scroll wheel in this update - the Tesla Model Y HW4.5 (Gen2 with vehicle CAN):
  # a real press while TACC was engaged and TACC off within 0.6 s of it (opendbc car/tesla/carstate.py update_gen2_wheel). Always-on
  # lateral ends with it (kovapilot AlwaysLateralRuntime) and the automatic cruise waits for Park. False on every other car.
  # KOVA kova_teslaautocruiseimpl_1211: 휠로 TACC 끔(테슬라 HW4.5) — 항시 조향도 같이 끔·자동 크루즈 P 까지 잠금, 다른 차는 늘 거짓.
  kovaWheelCancel @73 :Bool;

  fuelGauge @41 :Float32; # battery or fuel tank level from [0.0, 1.0]
  charging @43 :Bool;

  # KOVA: the stock camera's surrounding-vehicle cells (CAN-FD CCNC_0x162, camera bus, 20 Hz) and the stock HDA state
  # they depend on (CCNC_0x161 HDA_ICON). Filled only on cars with the Hyundai KOVA flag CANFD_SIDE_CELLS (kovaFlags; CCNC_0x162 with
  # 32 bytes on the camera bus in the fingerprint); all false / 0 otherwise. IONIQ 9 rlogs 2026-11-27/28: the camera
  # fills the cells only while its own HDA is on (HDA_ICON >= 1); the rear distance stops at 25.0 m and has no speed.
  struct SideCells {
    available @0 :Bool;  # the car sends the cells (flag); the values below are decoded
    fresh @1 :Bool;      # CCNC_0x161 and CCNC_0x162 both arrived within 0.2 s
    hdaIcon @2 :UInt8;   # CCNC_0x161 HDA_ICON: 0 hidden (stock HDA off), 1 gray, 2 green, 3 white, 5 cyan
    leftFront @3 :SideCell;
    rightFront @4 :SideCell;
    leftRear @5 :SideCell;
    rightRear @6 :SideCell;
    # KOVA: the road class the car's navigation sends (NAV_0x4A3 LINK_CLASS on the car bus, before any copy to the
    # camera): navLinkClass is valid while a frame arrived within 1 s. 1 is a controlled-access road, where the stock
    # HDA and the cells are on by themselves; on other roads the camera fills the cells only for a highway copy.
    navValid @7 :Bool;
    navLinkClass @8 :UInt8;
  }

  struct SideCell {
    status @0 :UInt8;     # the raw stock status
    detected @1 :Bool;    # status 1: a vehicle in the cell
    distance @2 :Float32; # m as the stock camera reports it (rear cells end at 25.0 m)
    lateral @3 :Float32;  # m, raw
  }

  struct WheelSpeeds {
    # optional wheel speeds
    fl @0 :Float32;
    fr @1 :Float32;
    rl @2 :Float32;
    rr @3 :Float32;
  }

  struct CruiseState {
    enabled @0 :Bool;
    speed @1 :Float32;
    speedCluster @6 :Float32;  # Set speed as shown on instrument cluster
    available @2 :Bool;
    standstill @4 :Bool;
    nonAdaptive @5 :Bool;

    deprecated :group {
      speedOffset @3 :Float32;
    }
  }

  enum GearShifter {
    unknown @0;
    park @1;
    drive @2;
    neutral @3;
    reverse @4;
    sport @5;
    low @6;
    brake @7;
    eco @8;
    manumatic @9;
  }

  # send on change
  struct ButtonEvent {
    pressed @0 :Bool;
    type @1 :Type;

    enum Type {
      unknown @0;
      leftBlinker @1;
      rightBlinker @2;
      accelCruise @3;
      decelCruise @4;
      cancel @5;
      lkas @6;
      altButton2 @7;
      mainCruise @8;
      setCruise @9;
      resumeCruise @10;
      gapAdjustCruise @11;
    }
  }

  deprecated :group {
    errors @0 :List(OnroadEventDEPRECATED.EventName);
    gas @3 :Float32;
    brake @5 :Float32;
    brakeLights @19 :Bool;
    steeringRateLimited @29 :Bool;
    canMonoTimes @12: List(UInt64);
    canRcvTimeout @49 :Bool;
    events @13 :List(OnroadEventDEPRECATED);
    clutchPressed @28 :Bool;
    engineRpm @46 :Float32;
  }
}

# ******* radar state @ 20hz *******

struct RadarData @0x888ad6581cf0aacb {
  errors @3 :Error;
  points @1 :List(RadarPoint);

  struct Error {
    canError @0 :Bool;
    radarFault @1 :Bool;
    wrongConfig @2 :Bool;
    radarUnavailableTemporary @3 :Bool;  # radar data is temporarily unavailable due to conditions the car sets
  }

  # similar to LiveTracks
  struct RadarPoint {
    # all fields required
    trackId @0 :UInt64;  # no trackId reuse
    dRel @1 :Float32;    # m from the front bumper of the car
    yRel @2 :Float32;    # m
    vRel @3 :Float32;    # m/s

    deprecated :group {
      aRel @4 :Float32; # m/s^2
      yvRel @5 :Float32; # m/s
      measured @6 :Bool;  # measurement VS estimate flag
    }
  }

  enum ErrorDEPRECATED {
    canError @0;
    fault @1;
    wrongConfig @2;
  }

  deprecated :group {
    canMonoTimes @2 :List(UInt64);
    errors @0 :List(ErrorDEPRECATED);
  }
}

# ******* car controls @ 100hz *******

struct CarControl {
  # must be true for any actuator commands to work
  enabled @0 :Bool;
  latActive @11: Bool;
  longActive @12: Bool;

  # Final actuator commands
  actuators @6 :Actuators;

  # Blinker controls
  leftBlinker @15: Bool;
  rightBlinker @16: Bool;
  # KOVA: openpilot lights the car's turn signal on that side (steering.auto_blinker: navigation turn or fork, or an
  # openpilot lane change). Hyundai CAN-FD with CarParams.kovaFlags SPAS_BLINKER and the panda flag only; leftBlinker /
  # rightBlinker above keep their stock meaning.
  kovaLeftTurnSignal @19: Bool;
  kovaRightTurnSignal @20: Bool;
  # KOVA kova_hillhold_fix_1201: openpilot holds the standing car (Hyundai CAN-FD angle steering with openpilot
  # longitudinal: SCC_CONTROL StopReq with a deceleration, opendbc/car/hyundai/standstill_hold.py), also while openpilot
  # cruise is off or in standby; it does not engage cruise. kovapilot decides when (kovapilot/longitudinal/standstill_hold.py),
  # panda accepts it only while the car stands or rolls slowly and never with an acceleration above 0.
  kovaStandstillHold @21: Bool;
  # KOVA kova_stopaeb2_1206 (janpoo 12/05 23:49:19, E1): openpilot longitudinal brakes for a standing or slow lead that the stock
  # camera SCC object and the driving model both see and that needs 2.5 m/s^2 or more to stop 2 m before it
  # (longitudinalPlan.kovaStoppedLeadBrake with longActive, kovapilot/longitudinal/stopped_scc_lead.py). Hyundai CAN-FD sends
  # the SCC request down at jerk 10 (0.2 m/s^2 a frame) with JerkLowerLimit 10 while it is set; nothing else changes.
  kovaStoppedLeadBrake @22: Bool;
  # KOVA kova_lfabtn_1208 (janpoo 12/08 17:40·18:03 A): always-on lateral is engaged now (selfdriveState.alwaysOnLateralEngaged, also while it pauses).
  # With CarParams.kovaFlags ALWAYS_ON_LATERAL_LFA_ONLY the car controller treats the panda flag ALWAYS_ON_LATERAL as always-on lateral
  # only while this is set (the LFA button turned it on); otherwise the flag alone means it, as before.
  # KOVA kova_lfabtn_1208: 항시 조향이 지금 켜져 있음(쉼 포함). LFA 로만 켜는 차(설정 끔)는 판다 비트가 있어도 이 칸일 때만 항시 조향으로 봄.
  kovaAlwaysOnLateralEngaged @23: Bool;
  # KOVA kova_adrvhold2_1209 (janpoo 12/09 23:24 ㉠A·㉡A·㉢A): the turn signal of kovaLeftTurnSignal /
  # kovaRightTurnSignal is the driver's (the one-touch hold or its lane change, labs steering.driver_blinker_adrv_hold): with the
  # panda flag CANFD_ADRV_BLINK_HOLD the car controller holds it by the camera ADRV_0x1ea byte 3 bits 5-6 instead of SPAS.
  # KOVA kova_adrvhold2_1209: 그 깜빡이가 운전자 것(원터치 유지·그 차선 변경) — 판다 비트가 있으면 SPAS 대신 0x1EA 유지 비트로.
  kovaTurnSignalHold @24: Bool;
  # KOVA kova_teslasoftovimpl_1211 4차 (janpoo 12/11 20:09:26 'A', 글 1580904340313481348): openpilot does not take the wheel back after
  # the driver ended a lane change against it during the Tesla steering pause, until the model ends that lane change
  # (modelV2.meta.kovaSteerHold, with latActive; kovapilot AutoLaneChange). On the Tesla Gen2 layout with GEN2_STEER_PAUSE the car
  # controller steers as in the pause (DAS_steeringControl NONE, the slow take back after it) and carState.kovaSteerPause stays
  # true; every other car ignores it.
  # KOVA kova_teslasoftovimpl_1211 4차: 붙듦 — ② 로 차선 변경을 끝낸 뒤 모델이 끝낼 때까지 다시 안 잡음, 테슬라 Gen2 쉼 비트 차만 봄.
  kovaSteerHold @25: Bool;

  orientationNED @13 :List(Float32);
  angularVelocity @14 :List(Float32);
  currentCurvature @17 :Float32;  # From vehicle model

  driverMonitoringEscalation @18 :Bool; # trigger the car's stock driver monitoring escalation

  cruiseControl @4 :CruiseControl;
  hudControl @5 :HUDControl;

  struct Actuators {
    # lateral commands, mutually exclusive
    torque @2: Float32;  # [0.0, 1.0]
    steeringAngleDeg @3: Float32;
    curvature @7: Float32;

    # longitudinal commands
    accel @4: Float32;  # m/s^2
    longControlState @5: LongControlState;

    # these are only for logging the actual values sent to the car over CAN
    gas @0: Float32;   # [0.0, 1.0]
    brake @1: Float32; # [0.0, 1.0]
    torqueOutputCan @8: Float32;   # value sent over can to the car
    speed @6: Float32;  # m/s

    enum LongControlState @0xe40f3a917d908282{
      off @0;
      pid @1;
      stopping @2;
      starting @3;
    }
  }

  struct CruiseControl {
    cancel @0: Bool;
    resume @1: Bool;
    override @4: Bool;

    deprecated :group {
      speedOverride @2: Float32;
      accelOverride @3: Float32;
    }
  }

  struct HUDControl {
    speedVisible @0: Bool;
    setSpeed @1: Float32;
    lanesVisible @2: Bool;
    leadVisible @3: Bool;
    visualAlert @4: VisualAlert;
    rightLaneVisible @6: Bool;
    leftLaneVisible @7: Bool;
    rightLaneDepart @8: Bool;
    leftLaneDepart @9: Bool;
    leadDistanceBars @10: Int8;  # 1-3: 1 is closest, 3 is farthest. some ports may utilize 2-4 bars instead
    navigationActive @11: Bool;  # KOVA: navigation info is being received (car navigation or a navigation app)
    # KOVA: the driving model sees the left / right lane line (modelV2.laneLineProbs, kovapilot/hud/lane_display.py)
    leftLaneLineSeen @12: Bool;
    rightLaneLineSeen @13: Bool;
    # KOVA: a lane change to that side would be allowed now (lane change mode and side-lane checks, modelV2.meta)
    leftLaneChangeAvailable @14: Bool;
    rightLaneChangeAvailable @15: Bool;
    # KOVA: the driver turned the steering off with the LFA button (kovapilot always-on lateral, also with cruise engaged):
    # the cluster LFA icon is hidden and the camera LFA follows, until the driver presses LFA again
    lateralOff @16: Bool;
    # KOVA kova_lanemode2_1202: the lane centering acts (kovapilot/lateral/lane_centering.py CenteringIcon: more than 1 s on,
    # more than 1 s off): the cluster LKA icon green instead of gray while openpilot steers (Hyundai CAN-FD CCNC_0x161)
    laneCentering @17: Bool;
    # KOVA kova_lcdisplay_1205 (janpoo 12/05 15:52 '1. B', 16:13): the cluster lane change display while openpilot steers
    # (carControl.latActive), decided once in kovapilot/hud/lane_change_display.py, KovaLink gets the same values
    # (clusterLaneChange): the arrow on the side of the driver's turn signal (carState.left/rightBlinker, both with the hazard
    # lights) and the target lane of a started lane change (laneChangeStarting, its laneChangeDirection only); all false
    # without openpilot steering (Hyundai CAN-FD CCNC_0x161 LCA_LEFT/RIGHT_ARROW and LANE_LEFT/RIGHT)
    leftLaneChangeArrow @18: Bool;
    rightLaneChangeArrow @19: Bool;
    leftLaneChangeTarget @20: Bool;
    rightLaneChangeTarget @21: Bool;
    # KOVA VW MEB cluster (carrotpilot port, ACC_19): filled by controlsd only on VW MEB (kovapilot/hud/vw_meb_cluster.py)
    leadDistance @22: Float32;  # m, radarState leadOne.dRel while it has a lead, else 0 -> ACC_19 Lead_Distance
    naviSpeedLimit @23: Int16;  # kph, speed camera / section limit openpilot slows for (0 none) -> ACC_Tempolimit + event 4
    # 0 none, 1 curve, 2 intersection turn, 3 fork / exit, 4 roundabout, 5 bottleneck, 8 following the road speed limit
    naviEventType @24: Int16;
    naviEventSpeed @25: Int16;  # kph target of the event (curve: sign is the direction, + right, - left) -> ACC_Event_Wunschgeschw
    leadLimiting @26: Bool;     # the lead sets the speed (plan source is a lead): the lead highlight goes before the km/h icon

    # not used with the dash, TODO: separate structs for dash UI and device UI
    audibleAlert @5: AudibleAlert;

    enum VisualAlert {
      # these are the choices from the Honda
      # map as good as you can for your car
      none @0;
      fcw @1;
      steerRequired @2;
      brakePressed @3;
      wrongGear @4;
      seatbeltUnbuckled @5;
      speedTooHigh @6;
      ldw @7;
    }

    enum AudibleAlert {
      none @0;

      engage @1;
      disengage @2;
      refuse @3;

      warningSoft @4;
      warningImmediate @5;

      prompt @6;
      promptRepeat @7;
      promptDistracted @8;
    }
  }

  deprecated :group {
    gas @1 :Float32;
    brake @2 :Float32;
    steeringTorque @3 :Float32;
    active @7 :Bool;
    roll @8 :Float32;
    pitch @9 :Float32;
    actuatorsOutput @10 :Actuators;
  }
}

struct CarOutput {
  # Any car specific rate limits or quirks applied by
  # the CarController are reflected in actuatorsOutput
  # and matches what is sent to the car
  actuatorsOutput @0 :CarControl.Actuators;
}

# ****** car param ******

struct CarParams {
  brand @0 :Text;  # Designates which group a platform falls under. Each folder in opendbc/car is assigned one brand string
  carFingerprint @1 :Text;
  fuzzyFingerprint @55 :Bool;

  notCar @66 :Bool;  # flag for non-car robotics platforms

  pcmCruise @3 :Bool;        # is openpilot's state tied to the PCM's cruise state?
  flags @64 :UInt32;         # flags for car specific quirks
  alphaLongitudinalAvailable @71 :Bool;

  minEnableSpeed @7 :Float32;
  minSteerSpeed @8 :Float32;
  steerAtStandstill @77 :Bool;  # is steering available at standstill? just check if it faults
  safetyConfigs @62 :List(SafetyConfig);
  alternativeExperience @65 :Int16;      # panda flag for features like no disengage on gas
  # KOVA kova_adrvonly2_1210 (janpoo 12/10 10:17 '가'·11:08 '추가 칸'·11:20): no longer set, now kovaFlags HyundaiKovaFlags.SPAS_BLINKER
  # (the car takes a turn signal in the parking ECU's SPAS frames). KOVA kova_adrvonly2_1210: 더는 안 씀 — kovaFlags 로 옮김.
  kovaSpasBlinkerDEPRECATED @78 :Bool;
  # KOVA kova_adrvonly2_1210 (janpoo 12/10 10:17 '가'·11:08 '추가 칸'·11:20): no longer set, now kovaFlags KovaFlags.ALWAYS_ON_LATERAL_LFA_ONLY
  # (always-on lateral setting off on an LFA button car). KOVA kova_adrvonly2_1210: 더는 안 씀 — kovaFlags 로 옮김.
  kovaAlwaysOnLateralLfaOnlyDEPRECATED @79 :Bool;
  # KOVA kova_adrvonly2_1210 (janpoo 12/10 10:17 '가'·11:08 '추가 칸'·11:20): the KOVA car flags, so flags above keeps
  # only the stock brand flags (commaai/opendbc): brand flags from the lowest bit up (HyundaiKovaFlags, TeslaKovaFlags in the
  # brand values.py, meaningful with that brand only) and brand-independent ones from the highest bit down (KovaFlags,
  # opendbc/car/kova_flags.py). The panda safety param bits stay in safetyConfigs.
  # KOVA kova_adrvonly2_1210: 우리 차 표시칸 — 순정 flags 칸엔 순정 표시만. 브랜드 묶음은 아래 비트부터, 브랜드 공통은 맨 위 비트부터.
  kovaFlags @80 :UInt32;

  # Car docs fields, not used for control
  maxLateralAccel @68 :Float32;
  autoResumeSng @69 :Bool;               # describes whether car can resume from a stop automatically

  # things about the car in the manual
  wheelbase @18 :Float32;       # [m] distance from rear axle to front axle
  centerToFront @19 :Float32;   # [m] distance from center of mass to front axle
  steerRatio @20 :Float32;      # [] ratio of steering wheel angle to front wheel angle

  # mass-normalized vehicle dynamics parameters
  rotationalInertiaPerMass @22 :Float32;  # [m^2] rotational inertia per unit mass
  tireStiffnessFactor @72 :Float32;  # scaling factor used in calculating tireStiffness[Front,Rear]
  tireStiffnessFrontPerMass @23 :Float32;  # [N/(rad*kg)] front tire stiffness per unit mass
  tireStiffnessRearPerMass @24 :Float32;   # [N/(rad*kg)] rear tire stiffness per unit mass

  longitudinalTuning @25 :LongitudinalPIDTuning;
  lateralTuning :union {
    pid @26 :LateralPIDTuning;
    indiDEPRECATED @27 :LateralINDITuningDEPRECATED;
    lqrDEPRECATED @40 :LateralLQRTuningDEPRECATED;
    torque @67 :LateralTorqueTuning;
  }

  steerLimitTimer @47 :Float32;  # time before steerLimitAlert is issued

  steerControlType @34 :SteerControlType;
  radarUnavailable @35 :Bool; # True when radar objects aren't visible on CAN or aren't parsed out
  stopAccel @60 :Float32; # Required acceleration to keep vehicle stationary

  steerActuatorDelay @36 :Float32; # Steering wheel actuator delay in seconds
  longitudinalActuatorDelay @58 :Float32; # Gas/Brake actuator delay in seconds
  openpilotLongitudinalControl @37 :Bool; # is openpilot doing the longitudinal control?
  carVin @38 :Text; # VIN number queried during fingerprinting
  dashcamOnly @41: Bool;
  passive @73: Bool;   # is openpilot in control?
  transmissionType @43 :TransmissionType;
  carFw @44 :List(CarFw);

  radarDelay @74 :Float32;
  fingerprintSource @49: FingerprintSource;
  networkLocation @50 :NetworkLocation;     # where our hardware is integrated into the car's CAN network

  wheelSpeedFactor @63 :Float32; # Multiplier on wheels speeds to computer actual speeds

  secOcRequired @75 :Bool;  # Car requires SecOC message authentication to operate
  secOcKeyAvailable @76 :Bool;  # Stored SecOC key loaded from params

  struct SafetyConfig {
    safetyModel @0 :SafetyModel;
    safetyParam @3 :UInt16;

    deprecated :group {
      safetyParam @1 :Int16;
      safetyParam2 @2 :UInt32;
    }
  }

  struct LateralParams {
    torqueBP @0 :List(Int32);
    torqueV @1 :List(Int32);
  }

  struct LateralPIDTuning {
    kpBP @0 :List(Float32);
    kpV @1 :List(Float32);
    kiBP @2 :List(Float32);
    kiV @3 :List(Float32);
    kf @4 :Float32;
  }

  struct LateralTorqueTuning {
    friction @3 :Float32;
    steeringAngleDeadzoneDeg @5 :Float32;
    latAccelFactor @6 :Float32;
    latAccelOffset @7 :Float32;

    deprecated :group {
      useSteeringAngle @0 :Bool;
      kp @1 :Float32;
      ki @2 :Float32;
      kf @4 :Float32;
      kd @8 : Float32;
    }
  }

  struct LongitudinalPIDTuning {
    kiBP @2 :List(Float32);
    kiV @3 :List(Float32);

    deprecated :group {
      kf @6 :Float32;
      deadzoneBP @4 :List(Float32);
      deadzoneV @5 :List(Float32);
      kpBP @0 :List(Float32);
      kpV @1 :List(Float32);
    }
  }

  struct LateralINDITuningDEPRECATED {
    outerLoopGainBP @4 :List(Float32);
    outerLoopGainV @5 :List(Float32);
    innerLoopGainBP @6 :List(Float32);
    innerLoopGainV @7 :List(Float32);
    timeConstantBP @8 :List(Float32);
    timeConstantV @9 :List(Float32);
    actuatorEffectivenessBP @10 :List(Float32);
    actuatorEffectivenessV @11 :List(Float32);

    deprecated :group {
      outerLoopGain @0 :Float32;
      innerLoopGain @1 :Float32;
      timeConstant @2 :Float32;
      actuatorEffectiveness @3 :Float32;
    }
  }

  struct LateralLQRTuningDEPRECATED {
    scale @0 :Float32;
    ki @1 :Float32;
    dcGain @2 :Float32;

    # State space system
    a @3 :List(Float32);
    b @4 :List(Float32);
    c @5 :List(Float32);

    k @6 :List(Float32);  # LQR gain
    l @7 :List(Float32);  # Kalman gain
  }

  enum SafetyModel {
    silent @0;
    hondaNidec @1;
    toyota @2;
    elm327 @3;
    gm @4;
    hondaBoschGiraffe @5;
    ford @6;
    cadillac @7;
    hyundai @8;
    chrysler @9;
    tesla @10;
    subaru @11;
    gmPassive @12;
    mazda @13;
    nissan @14;
    volkswagen @15;
    toyotaIpas @16;
    allOutput @17;
    gmAscm @18;
    noOutput @19;  # like silent but without silent CAN TXs
    hondaBosch @20;
    volkswagenPq @21;
    subaruPreglobal @22;  # pre-Global platform
    hyundaiLegacy @23;
    hyundaiCommunity @24;
    volkswagenMlb @25;
    hongqi @26;
    body @27;
    hyundaiCanfd @28;
    volkswagenMqbEvo @29;
    chryslerCusw @30;
    psa @31;
    fcaGiorgio @32;
    rivian @33;
    volkswagenMeb @34;
    byd @35;
    volvo @36;
    bmw @37;
    mg @38;
  }

  enum SteerControlType {
    torque @0;
    angle @1;
    curvature @2;
  }

  enum TransmissionType {
    unknown @0;
    automatic @1;  # Traditional auto, including DSG
    manual @2;  # True "stick shift" only
    direct @3;  # Electric vehicle or other direct drive
    cvt @4;
  }

  struct CarFw {
    ecu @0 :Ecu;
    fwVersion @1 :Data;
    address @2 :UInt32;
    subAddress @3 :UInt8;
    responseAddress @4 :UInt32;
    request @5 :List(Data);
    brand @6 :Text;
    bus @7 :UInt8;
    logging @8 :Bool;
    obdMultiplexing @9 :Bool;
  }

  enum Ecu {
    eps @0;
    abs @1;
    fwdRadar @2;
    fwdCamera @3;
    engine @4;
    unknown @5;
    transmission @8; # Transmission Control Module
    hybrid @18; # hybrid control unit, e.g. Chrysler's HCP, Honda's IMA Control Unit, Toyota's hybrid control computer
    srs @9; # airbag
    gateway @10; # can gateway
    hud @11; # heads up display
    combinationMeter @12; # instrument cluster
    electricBrakeBooster @15;
    shiftByWire @16;
    adas @19;
    cornerRadar @21;
    hvac @20;
    parkingAdas @7;  # parking assist system ECU, e.g. Toyota's IPAS, Hyundai's RSPA, etc.
    epb @22;  # electronic parking brake
    telematics @23;
    body @24;  # body control module

    # Toyota only
    dsu @6;

    # Honda only
    vsa @13; # Vehicle Stability Assist
    programmedFuelInjection @14;

    debug @17;
  }

  enum FingerprintSource {
    can @0;
    fw @1;
    fixed @2;
  }

  enum NetworkLocation {
    fwdCamera @0;  # Standard/default integration at LKAS camera
    gateway @1;    # Integration at vehicle's CAN gateway
  }

  deprecated :group {
    mass @17 :Float32;
    steerRatioRear @21 :Float32;
    lateralParams @48 :LateralParams;
    enableGasInterceptor @2 :Bool;
    enableCamera @4 :Bool;
    enableApgs @6 :Bool;
    steerLimitAlert @28 :Bool;
    steerRateCost @33 :Float32;
    isPandaBlack @39 :Bool;
    hasStockCamera @57 :Bool;
    safetyParam @10 :Int16;
    safetyModel @9 :SafetyModel;
    safetyModelPassive @42 :SafetyModel = silent;
    minSpeedCan @51 :Float32;
    communityFeature @46: Bool;
    startingAccelRate @53 :Float32;
    steerMaxBP @11 :List(Float32);
    steerMaxV @12 :List(Float32);
    gasMaxBP @13 :List(Float32);
    gasMaxV @14 :List(Float32);
    brakeMaxBP @15 :List(Float32);
    brakeMaxV @16 :List(Float32);
    directAccelControl @30 :Bool;
    maxSteeringAngleDeg @54 :Float32;
    longitudinalActuatorDelayLowerBound @61 :Float32;
    stoppingControl @31 :Bool; # Does the car allow full control even at lows speeds when stopping
    radarTimeStep @45: Float32 = 0.05;  # time delta between radar updates, 20Hz is very standard
    enableDsu @5 :Bool;        # driving support unit
    enableBsm @56 :Bool;       # blind spot monitoring
    vEgoStarting @59 :Float32; # Speed at which the car goes into starting state
    startAccel @32 :Float32; # Required acceleration to get car moving
    startingState @70 :Bool; # Does this car make use of special starting state
    vEgoStopping @29 :Float32; # Speed at which the car goes into stopping state
    stoppingDecelRate @52 :Float32; # m/s^2/s while trying to stop
  }
}
