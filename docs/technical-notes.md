# 开发者技术说明（`bf1-third-person-offline` `v0.1.0`）

> 本文档面向希望用 Frosty Editor 复现或基于本 Mod 继续修复翻越 / A/D 抖动问题的开发者。

## 1. 仅修改的 2 个 EBX 资产

1. `Gameplay/Characters/Soldiers/MpSoldier`（`9697f666-aff6-4035-ac81-148ac0e840f3`）
   - `SoldierCameraComponentData[352].AuthoritativeEyePosition` = **`true`**（原版默认；改为 `false` 会导致 1P 相机穿入头颈模型与开镜遮挡）
   - 新增 `PropertyConnection[412]`：
     - `Source`: `AimEntityData[10]`（`00000000-0000-0000-0000-00000000000a`） / `0x3C6C4A0C`（`AimTransform`）
     - `Target`: `LogicPrefabReferenceObjectData[8]`（`0c0d20d0-edc4-422f-b455-991fa0118046`，指向 `MPSoldier_AnimationPrefab`） / `SoldierWorldTransform`
     - `Flags`: `0x00000012`（`Realm=Client`, `PropType=Interface`）
   - 校验基线：`property_count=413, event_count=866, link_count=161, issue_count=0`

2. `Gameplay/Characters/Soldiers/MPSoldier_AnimationPrefab`（`69dd9061-b034-11e3-ba61-919046b35198`）
   - `InterfaceDescriptorData.Fields[20]`：`SoldierWorldTransform`（`FieldAccessType_Target`, `Value=""`）
   - 核心 3P 节点：
     - `BoolEntityData`（`1817ee1e-5200-2d74-24fd-6f8758d6efcd`）
     - `CameraEntityData`（`824bf82d-300b-14d0-3110-e8ef328c41f3`）：`Priority=100`, `ExposureMode=ExposureMode_AutoExposure`, `FocalLength=35`, `FocusDistance=1000`, `Aperture=8`, `ShutterSpeed=50`, `ISO=100`, `SpotMeterScale=1`
     - `FrameInterpolatedTransformData`（`7ea3563f-c583-f4f9-a992-b3f9f781fd78`）：`object_flags.client_property=true`（无 `Realm` 字段）
     - `PlayerInputTriggerEntityData`（`be482069-95ac-7836-a607-79de4dc624d6`）：`Realm=Realm_Client`, `EntryInputActions=-139230237`（`ConceptToggleCamera` / `C` 键）, `HoldDownTime=0.0`, `EnabledFromStart=false`, `SendTriggerEvents=true`
     - `TransformMultiplierEntityData`（`ba9eddac-debf-61e1-3166-8174c42cdd46`）：`Realm=Realm_Client`, `In1="(-180/0/-180) (1/1/1) (0/0.25/-3)"`
     - `CompareBoolEntityData`（`d8abedce-4218-1d07-2ca1-32049632655a`）
   - 属性连接（均为 `flags=0x00000002`, `Realm=Client`, `PropType=Default`）：
     - `PC[48]`: `InterfaceDescriptorData.SoldierWorldTransform` → `TransformMultiplierEntityData.In2`
     - `PC[49]`: `TransformMultiplierEntityData.0x0b87df4b`（`Out`）→ `FrameInterpolatedTransformData.0x00597302`（`In`）
     - `PC[50]`: `BoolEntityData.0x0d6ef36e`（`Value`）→ `CompareBoolEntityData.0x7c80c0cb`（`Bool`）
     - `PC[51]`: `FrameInterpolatedTransformData.0x0b87df4b`（`Out`）→ `CameraEntityData.0x87525469`（`Transform`）
   - 事件连接（均为 `EventConnectionTargetType_Client`）：
     - `EV[115]`: `LocalPlayerFilterEntityData.Out` → `PlayerInputTriggerEntityData.Enable`
     - `EV[116]`: `PlayerInputTriggerEntityData.OnTrigger` → `BoolEntityData.Toggle`
     - `EV[117]`: `CompareBoolEntityData.OnTrue` → `CameraEntityData.TakeControl`
     - `EV[118]`: `CompareBoolEntityData.OnFalse` → `CameraEntityData.ReleaseControl`
     - `EV[119]`: `InterfaceDescriptorData.0x237a39a8` → `PlayerInputTriggerEntityData.Disable`
     - `EV[120]`: `InterfaceDescriptorData.0x237a39a8` → `BoolEntityData.SetFalse`
   - 校验基线：`property_count=52, event_count=121, link_count=68, issue_count=0`

## 2. 常用寒霜哈希速查

| 名称 | 十六进制 | 说明 |
| --- | --- | --- |
| `In` / `Out` | `0x00597302` / `0x0B87DF4B` | 通用输入 / 输出 |
| `In1` / `In2` | `0x0B87D373` / `0x0B87D370` | 矩阵/逻辑输入 |
| `Transform` | `0x87525469` | `CameraEntityData` 世界矩阵 |
| `AimTransform` | `0x3C6C4A0C` | `AimEntityData` 瞄准矩阵（含 Yaw+Pitch） |
| `EyeTransform` | `0x4EEBE090` | 仅 Yaw，无 Pitch |
| `CurrentCameraTransform` | `0x191DBE19` | 勿接回 `CameraEntityData`（回环飞天） |
| `Value` / `Bool` | `0x0D6EF36E` / `0x7C80C0CB` | `BoolEntityData` / `CompareBoolEntityData` |
| `IsVaulting` | `0x74D764C5` | `VaultComponentData` 翻越状态（进入态后才为 `true`） |

## 3. 待修复问题线索（供后续 PR 参考）

1. **3P 翻窗与普通翻越障碍物失败**：
   - 已知：`VaultComponentData.IsVaulting` 仅在翻越状态成立后置 `true`，因此哪怕接了 `NOT IsVaulting` 门控（且实测已能把镜头切回 1P），仍赶不上按下空格 `T=0` 帧的初始视线检测。
   - 已知否定路线：`SoldierCameraComponentData.AuthoritativeEyePosition = false` 会导致 1P 穿模与开镜遮挡。
   - 建议方向：调查翻越系统读取视线/相机源的组件，或在 `CameraEntityData` `Priority` / `Vault` 前置输入检测（如 `Space` / `ConceptJump` 状态）上做验证。
2. **A/D 左右横移人物模型轻微掉帧/抖动**：
   - 已知：W/S 前后移动与鼠标转向较稳，仅 A/D 横移可见轻微掉帧感。
   - 建议方向：检查 `FrameInterpolatedTransformData` 的更新顺序/属性（或对照 `Gameplay/Vehicles/Horse/Horse_Camera` 中的 `CameraInertiaTransformEntityData`），并对比 `AimTransform` 与 `SoldierEntityData` 横向位置更新周期。

## 4. `xdelta3` 补丁重建与校验方法

```powershell
# 编码示例
xdelta3.exe -f -e -9 -s "<原版Patch文件>" "<Frosty生成的ModData文件>" "<输出.vcdiff>"

# 反向还原验证示例
xdelta3.exe -f -d -s "<原版Patch文件>" "<输出.vcdiff>" "<临时文件>"
Get-FileHash -Algorithm SHA256 "<临时文件>", "<Frosty生成的ModData文件>"
```

全部 137 份 `.vcdiff` 与 2 个去重负载的校验值记录在 `patches/manifest.sha256`。
