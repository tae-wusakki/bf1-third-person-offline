# 开发者技术说明（`bf1-third-person-offline` `v0.2.0`）

> 本文档面向希望用 Frosty Editor 复现或基于本 Mod 继续开发的开发者。

## 1. 仅修改的 2 个 EBX 资产

1. `Gameplay/Characters/Soldiers/MpSoldier`（`9697f666-aff6-4035-ac81-148ac0e840f3`）
   - `SoldierCameraComponentData[352].AuthoritativeEyePosition` = **`true`**（保持原版默认；改 `false` 会导致 1P 穿模与开镜遮挡）
   - `VaultComponentData[415]` 保持原版默认：`DetectDistance=1.5`、`DetectDistanceMoving=3.0`
   - 新增 `PropertyConnection[412]`：
     - `Source`: `AimEntityData[10]`（`00000000-0000-0000-0000-00000000000a`） / `0x3C6C4A0C`（`AimTransform`）
     - `Target`: `LogicPrefabReferenceObjectData[8]`（`0c0d20d0-edc4-422f-b455-991fa0118046`，指向 `MPSoldier_AnimationPrefab`） / `SoldierWorldTransform`
     - `Flags`: `0x00000012`（`Realm=Client`, `PropType=Interface`）
   - 校验基线：`property_count=413, event_count=866, link_count=161, issue_count=0`

2. `Gameplay/Characters/Soldiers/MPSoldier_AnimationPrefab`（`69dd9061-b034-11e3-ba61-919046b35198`）
   - `InterfaceDescriptorData.Fields[20]`：`SoldierWorldTransform`（`FieldAccessType_Target`, `Value=""`）
   - **基础 3P 节点**（`v0.1.0`）：
     - `BoolEntityData`（`1817ee1e-5200-2d74-24fd-6f8758d6efcd`）：`Is3P`
     - `CameraEntityData`（`824bf82d-300b-14d0-3110-e8ef328c41f3`）：`Priority=100`, `AutoExposure`, `FocalLength=35`, `FocusDistance=1000`, `Aperture=8`, `ShutterSpeed=50`, `ISO=100`, `SpotMeterScale=1`, `Fov=70.0`
     - `FrameInterpolatedTransformData`（`7ea3563f-c583-f4f9-a992-b3f9f781fd78`）：保留节点但 **`PC[51]` 已绕过**（A/D 横移丝滑修复）
     - `PlayerInputTriggerEntityData`（`be482069-95ac-7836-a607-79de4dc624d6`）：`Realm_Client`, `EntryInputActions=-139230237`（`ConceptToggleCamera` / `C` 键）, `HoldDownTime=0.0`, `EnabledFromStart=false`, `SendTriggerEvents=true`
     - `TransformMultiplierEntityData`（`ba9eddac-debf-61e1-3166-8174c42cdd46`）：`Realm_Client`, 默认 `In1="(-180/0/-180) (1/1/1) (0/0.25/-3)"`
     - `CompareBoolEntityData`（`d8abedce-4218-1d07-2ca1-32049632655a`）
   - **右键 ADS 缩放与右肩偏移节点**（`v0.2.0`，均 `Realm_Client`，注意按原版同类节点补齐 `object_flags` 高字节）：
     - `PlayerInputTriggerEntityData`（`31b5bcdf-0f78-47e1-ed1c-5321ac9e53bd`，`flags` 高字节 `0x2B`）：`EntryInputActions=1018302687`（`VeniceSoldierInputMapping[59]` `ConceptZoom`）, `HoldDownTime=0.0`, `EnabledFromStart=false`, `SendTriggerEvents=true`
     - `CompareFloatEntityData`（`ed6d4a81-b4ea-19d8-5de6-cbee605774f0`，`0x2B`）：`A=0.0`, `B=0.5`, `TriggerOnPropertyChange=true`, `TriggerOnStart=true`
     - `BoolEntityData`（`29fd3e8a-4aab-6960-4f88-044e393bca38`，`0x2B`）：`ZoomBool`, `DefaultValue=false`
     - `ConditionalFloatEntityData`（`e0065908-0556-d751-391e-6ad2e6e28c0d`，`0x08`）：`ValueIfFalse=70.0`, `ValueIfTrue=45.0`
     - `FloatInterpolatorEntityData`（`8ddc8e6c-717f-bc09-11a6-0d4fdd582e13`，`0x09`）：`In=70.0`, `DefaultValue=70.0`, `Duration=0.2`, `Linear/EaseIn`
     - `ConditionalTransformEntityData`（`ee61159b-0233-0471-8a88-819b01c4779e`，`0x08`）：`ValueIfFalse=(-180/0/-180) (1/1/1) (0/0.25/-3)`, `ValueIfTrue=(-180/0/-180) (1/1/1) (-0.35/0.15/-1.45)`（右肩偏移为负 X）
     - `TransformInterpolatorEntityData`（`3bf69400-a91c-39d3-c567-c90057ec0f5e`，`0x09`）：`In`/`DefaultValue=(-180/0/-180) (1/1/1) (0/0.25/-3)`, `Duration=0.2`, `Linear/EaseIn`（注：无 `UseVelocity`/`Velocity` 字段）
   - **原生 ADS 中心圆点准星节点**（`v0.2.0`，复刻 `Gameplay/Vehicles/Common/HUD/SimpleCrosshair` 结构，无需新增 Bundle）：
     - `AndEntityData`（`5d98cd87-ae97-2ff2-83ac-9c977ef5afdf`，`0x09`）：`Realm_Client`, `InputCount=2`
     - `BFUIDynamicHudWidgetReferenceEntityData`（`50ec6b04-37b7-3f14-f38b-5df2c1fa45da`，`0x09`）：`CenterWidgetOnScreen=true`, `Enabled=false`, `LocalPlayerId_Invalid`, `SubRealm_All`, `Blueprint=External: UI/HUD/VehicleHUD/CrosshairDotScreenRoot`（`d8b37768-445e-4e59-a989-6ac70c1adfb7` / `08bd5db3-4d21-4382-b6d0-bb50003212e8`）
     - `BFUIProfileOptionColorStringToVec4EntityData`（`bf8bd967-9a19-ea34-302c-ebbd5fb23fe0`，`0x01`）：`Option=External: profile/OptionCrosshairColor`
     - `BFUIProfileOptionFloatEntityData`（`834bc3c7-e5bb-395e-16d8-1bb5e88f46ea`，`0x00`）：`Option=External: profile/OptionCrosshairVisibility`, `InValue=1.0`, `SetOnPropertyChange=true`, `LocalPlayerId_0`
     - `BFUIProfileOptionFloatEntityData`（`a3ce9d95-11d6-6683-82a9-6610cb04cee9`，`0x01`）：`Option=External: profile/OptionCrosshairScale`, `InValue=1.0`, `SetOnPropertyChange=true`, `LocalPlayerId_0`
   - **关键连线增量**：
     - `PC[51]`：`TransformMultiplierEntityData.0x0b87df4b` → `CameraEntityData.0x87525469`（`0x02`，绕过 `FrameInterpolatedTransformData`）
     - `PC[52..58]`：右键 Trigger → `CompareFloat.A` → `ZoomBool` → `ConditionalFloat`/`ConditionalTransform` (`.0xac996e7a` `Output`) → `FloatInterp`/`TransformInterp` (`.0x0b87df4b` `Out`) → `Camera.Fov` (`0x0b87b7da`) / `TM.In1` (`0x0b87d373`)（均 `0x02`）
     - `PC[59..61]`：`Is3P` / `ZoomBool` → `And` (`In1`/`In2`) → `Widget.Enabled` (`0x0028a000`)（均 `0x02`）
     - `PC[62]`：`And.Out` → `Widget.Visible` (`0x35bc69ab`，`0x22` Exposed）
     - `PC[63..65]`：`Color`/`Visibility`/`Scale` → `Widget` (`0x717c3ed4` / `0x71117d5d` / `0x729fca71`，均 `0x12` Interface）
     - `EV[121..125]`：`LPF.Out -> ZoomTrigger.Enable`、`IDD.0x237a39a8 -> ZoomTrigger.Disable` & `ZoomBool.SetFalse`、`ZoomCompare.(A>B 0x0b87bdd8) -> ZoomBool.SetTrue`、`ZoomCompare.(A<=B 0x7c7f6a47) -> ZoomBool.SetFalse`
   - 校验基线：`property_count=66, event_count=126, link_count=68, issue_count=0`

> 注：Frosty 重载工程后对象列表下标可能重排，复现/排查时建议按 `type` 或 `class_guid` 定位而非硬编码下标。

## 2. 常用寒霜哈希速查

| 名称 | 十六进制 | 说明 |
| --- | --- | --- |
| `In` / `Out` / `Output` | `0x00597302` / `0x0B87DF4B` / `0xAC996E7A` | 通用输入 / 输出 / `Conditional*` 输出 |
| `In1` / `In2` | `0x0B87D373` / `0x0B87D370` | 矩阵/逻辑输入 |
| `Transform` / `Fov` | `0x87525469` / `0x0B87B7DA` | `CameraEntityData` 矩阵 / 视场角 |
| `AimTransform` | `0x3C6C4A0C` | `AimEntityData` 瞄准矩阵（含 Yaw+Pitch） |
| `EyeTransform` | `0x4EEBE090` | 仅 Yaw，无 Pitch |
| `CurrentCameraTransform` | `0x191DBE19` | 勿接回 `CameraEntityData`（回环飞天） |
| `Value` / `Bool` / `Condition` | `0x0D6EF36E` / `0x7C80C0CB` / `0x6B535A76` | 常用布尔/数值端口 |
| `A>B` / `A<=B` | `0x0B87BDD8` / `0x7C7F6A47` | `CompareFloatEntityData` 输出事件 |
| `SetTrue` / `SetFalse` | `0xA4253151` / `0x27D4023A` | `BoolEntityData` 输入事件 |
| `IsVaulting` | `0x74D764C5` | `VaultComponentData` 翻越状态（进入态后才置 `true`） |

## 3. 已验证否定路线（供后续 PR 避免重复踩坑）

1. **`VaultComponentData` 探测距离拉大**（`DetectDistance=5.0`, `DetectDistanceMoving=6.5`）：仍无法在 3P 下翻越窗户或矮墙，已还原回 `1.5` / `3.0`。
2. **`NOT IsVaulting` 门控**：虽能切回 1P，但 `IsVaulting` 在按空格 `T=0` 检测帧之后才置 `true`。
3. **`SoldierCameraComponentData.AuthoritativeEyePosition = false`**：会导致 1P 穿入头颈模型与开镜遮挡，已还原为 `true`。
4. **原生 `ChaseCameraData`（`Cameras[1]` + `PlayerEntryComponentData[306].CameraIndex=1`）**：独立分支验证后止损归档。

## 4. `xdelta3` 补丁重建与校验方法

```powershell
# 编码示例
xdelta3.exe -f -e -9 -s "<原版Patch文件>" "<Frosty生成的ModData文件>" "<输出.vcdiff>"

# 反向还原验证示例
xdelta3.exe -f -d -s "<原版Patch文件>" "<输出.vcdiff>" "<临时文件>"
Get-FileHash -Algorithm SHA256 "<临时文件>", "<Frosty生成的ModData文件>"
```

全部 137 份 `.vcdiff` 与 2 个去重负载的校验值记录在 `patches/manifest.sha256`。
