# BF1 Third Person Offline（《战地 1》离线纯第三人称 Mod）

> **致谢与声明**：本项目**基于 MSK 大佬的 `bf1offline`（《战地 1》离线版）所开发与适配**。  
> 本仓库**不包含**任何 `bf1offline` 本体、免 DRM 程序、第三方插件 DLL 或 EA/DICE 完整原始游戏资产。仅提供免 Frosty 差分补丁（`xdelta3` `.vcdiff`）、启动/安装/卸载批处理脚本及技术文档。

- **当前版本**：`v0.2.0`（纯第三人称，零单人资产注入、零额外功能干扰）
- **适用范围**：仅限离线人机对局（**严禁**用于官方联机服务器；切回官方联机请先卸载并按 `bf1offline` 说明还原）
- **核心特点**：
  - 玩家**无需安装 Frosty Editor 或 Frosty Mod Manager**；
  - 默认按 **`C`** 键实时切换第一人称 / 第三人称，**按住鼠标右键**平滑缩焦并切入右肩微越肩视角 + 中心圆点准星；
  - 安装脚本采用 `mklink /H`（硬链接）+ `mklink /J`（目录联接）+ `xdelta3` 差分合成，**无需管理员权限、不修改任何原版游戏文件**；
  - 整个补丁负载仅约 **`0.18 MB`**（137 份 `.vcdiff` 差分 `61,125 B` + 2 个去重编译负载 `123,914 B`）。

---

## `v0.2.0` 更新内容

1. **A/D 横移丝滑修复**：
   - 绕过 `FrameInterpolatedTransformData`，将 `TransformMultiplierEntityData.Out` 直连 `CameraEntityData.Transform`，消除第三人称 `A`/`D` 左右横移时的帧间插值抖动/卡顿感。
2. **第三人称右键 ADS 瞄准（缩焦 + 右肩微越肩）**：
   - 在第三人称下按下右键（`ConceptZoom`），经 `0.2s` 线性平滑过渡将 FOV 由 **`70° → 45°`**、镜头局部偏移由 `(0, 0.25, -3.0)` 前移至右肩微越肩 **`(-0.35, 0.15, -1.45)`**；
   - 松开右键或阵亡/退出时自动复位，不影响第一人称视角。
3. **第三人称 ADS 专属原生圆点准星**：
   - 在 `MPSoldier_AnimationPrefab` 内通过原生 `BFUIDynamicHudWidgetReferenceEntityData` 动态挂载全图公共包中的 `UI/HUD/VehicleHUD/CrosshairDotScreenRoot`；
   - 仅在 **`Is3P && IsZooming`** 时点亮，自动同步玩家游戏设置里的准星颜色、透明度与缩放；松开右键、阵亡或切回第一人称立即隐藏，**不修改任何武器资产或 `BFCrosshairTypeAsset`**，第一人称机瞄/开镜 100% 不受影响。

---

## 快速安装与使用（玩家向）

### 前置条件
- 已安装正版《战地 1》并自行配置好 **MSK 大佬的 `bf1offline`**；
- 游戏目录位于 **NTFS** 分区（硬链接要求）。

### 使用步骤
1. 将本仓库完整内容（或 Release `Source code (zip)`）解压到《战地 1》游戏根目录（与 `bf1.exe` 同级）。
2. 双击 **`1_安装第三人称.bat`**：
   - 自动创建 `ModData\ThirdPerson\`（`Data`/`Update` 走目录联接，未修改的 `Patch\` 文件走硬链接）；
   - 使用 `tools\xdelta3.exe` 合成 137 个差异文件并写入 36 个新增文件。
3. 双击 **`2_启动第三人称.bat`**：
   - 自动以 `-dataPath "./ModData/ThirdPerson"` 启动离线对局（不自动拉起任何额外第三方工具）。
4. 局内操作：
   - 按 **`C`** 键切换 **1P ↔ 3P**；
   - 第三人称下按住**鼠标右键**进入右肩缩焦瞄准并显示中心圆点准星；
   - 阵亡或离开载体时自动释放第三人称相机并复位缩放与准星。
5. 卸载还原：双击 **`3_卸载还原.bat`**（先安全拆除 `Data`/`Update` 目录联接，再删除 `ModData\ThirdPerson\`，原版文件零改动）。

> *备选方式*：若你本身已装 Frosty Mod Manager，也可直接使用 Release 中附带的 `.fbmod` 加载。

---

## 已知限制（`v0.2.0`）

- **第三人称下翻窗 / 翻越障碍物失败**：
  - 受引擎底层 `ClientVaultComponent` 检测逻辑限制，在自定义第三人称相机下直接按空格无法完成翻窗及普通翻越（已验证拉大 `VaultComponentData` 探测距离及改用原生 `ChaseCameraData` 均无法直接解决步兵翻越）；
  - **临时用法**：翻窗或翻越矮墙/掩体前先按 **`C`** 切回第一人称，翻过后再按 **`C`** 切回第三人称。

---

## 实现路径（从原理到免 Frosty 发布）

本项目只修改了 **2 个全局 EBX 资产**，不新增独立顶层资产、不新增 Bundle、不注入任何进程、不改写任何原版文件：

- `Gameplay/Characters/Soldiers/MpSoldier`（`9697f666-aff6-4035-ac81-148ac0e840f3`）
- `Gameplay/Characters/Soldiers/MPSoldier_AnimationPrefab`（`69dd9061-b034-11e3-ba61-919046b35198`）

### 1. 相机与 A/D 丝滑数据流（Yaw + Pitch 全跟随、180° 修正、0 帧插值延迟）

```text
MpSoldier
 └─ AimEntityData[10].AimTransform (0x3C6C4A0C, Client, Interface, flags=0x12)
      │  (PC[412]: 眼部原点、完整水平偏航+垂直俯仰、+Z 朝前、无自反馈回环)
      ▼
MPSoldier_AnimationPrefab
 └─ InterfaceDescriptorData.SoldierWorldTransform (FieldAccessType_Target)
      └─ TransformMultiplierEntityData (In2)
           ▲  In1 由 ADS 局部偏移插值器驱动（腰射 (0, 0.25, -3.0) ↔ 右肩 (-0.35, 0.15, -1.45)）
           │  (绕 Y 轴旋转 180° 对齐 CameraEntityData 默认 -Z 视线)
           ▼  [PC[51] 直连，绕过 FrameInterpolatedTransformData 消除 A/D 横移抖动]
         CameraEntityData (Priority=100, AutoExposure, FocalLength=35, Fov: 70° ↔ 45°)
```

### 2. 按键切换、右键 ADS 与原生圆点准星

```text
LocalPlayerFilterEntityData.Out ──▶ C 键 Trigger (-139230237) ──▶ Is3P Bool ──▶ Take/ReleaseControl
                               └─▶ Zoom Trigger (1018302687) ──▶ CompareFloat (A>B / A<=B) ──▶ ZoomBool
                                                                    ├─▶ ConditionalFloat (70/45) → FloatInterp (0.2s) → Camera.Fov
                                                                    └─▶ ConditionalTransform → TransformInterp (0.2s) → TM.In1
Is3P && ZoomBool ──▶ AndEntityData ──▶ BFUIDynamicHudWidgetReferenceEntityData (CrosshairDotScreenRoot)
                                       └─ 自动读取 OptionCrosshairColor / Visibility / Scale
退出/阵亡事件 (0x237a39a8) ──▶ Disable 双触发器 + SetFalse 双 Bool
```

### 3. 免 Frosty 分发原理

1. 由 Frosty Editor 基于定版工程 `bf1_3p_v020_release_clean.fbproject` 构建 `ModData\Editor\patch\`；
2. 逐文件对比游戏原版 `Patch\` 目录：
   - **137 个改动文件**（原约 `376.92 MB` → 改后 `340.27 MB`）使用 `xdelta3 -e -9` 生成 `.vcdiff` 差分（合计 **`61,125 B` ≈ `0.06 MB`**），并逐个执行反向还原 + SHA-256 100% 校验；
   - **36 个新增 `.cas` 文件**经 SHA-256 去重后合并为 **2 个小负载**（`mp_payload.cas` `99,628 B` + `sp_payload.cas` `24,286 B`，合计 **`123,914 B`**）；
3. 玩家侧 `1_安装第三人称.bat` 通过 `mklink /J`、`mklink /H` 和 `xdelta3 -d` 在本地 `ModData\ThirdPerson\` 合成完整数据目录，再用 `-dataPath "./ModData/ThirdPerson"` 启动。

### 4. 开发与排查踩坑复盘

| 问题 | 现象 | 实测根因与结论 |
| --- | --- | --- |
| `EyeTransform` 无俯仰 | 上下转视角时 3P 不跟随 | `SoldierEntityData.EyeTransform`（`0x4EEBE090`）仅含水平 Yaw，改接 `AimEntityData[10].AimTransform`（`0x3C6C4A0C`） |
| `CurrentCameraTransform` 飞天 | 开启 3P 后镜头直飞高空 | `0x191DBE19` 读取当前激活视口相机本身，接回 `CameraEntityData` 形成每帧累加自反馈回环 |
| 镜头反拍正脸 / 越左肩 | 视角朝后或偏左肩 | `AimTransform` 前方 `+Z`，`CameraEntityData` 看向 `-Z`，需绕 Y 轴旋 `180°`；该旋转基下 `Trans.x=+0.35` 为左肩，改 `-0.35` 为右肩 |
| 64 个 AI 抢相机/准星 | 按 `C` 随机跳到别人身上 | 必须接 `LocalPlayerFilterEntityData.Out`，不能用全场触发的 `LocalPlayerEventEntityData` |
| A/D 横移轻微掉帧/抖动 | `v0.1.0` 左右移动发涩 | `FrameInterpolatedTransformData` 引入 1 帧插值相位差；`v0.2.0` 改为 `TM.Out` 直连 `Camera.Transform` 后丝滑 |
| `v0.2.0` 新节点无响应 | 仅连线不派发事件/属性 | 新建实体必须对齐原版同类节点的 `object_flags` 高字节（如 `ce/cp` 位 `0x2B`、`cp` 位 `0x08`/`0x09`） |
| 翻窗/翻矮墙失败 | 距离拉大与 `IsVaulting` 门控均无效 | `DetectDistance=5.0/6.5` 与 `IsVaulting` 延迟置位均未解决；原生 `ChaseCameraData` 独立分支已验证后止损归档 |
| 单人 `AssetBank` 注入 | 加载亚眠必闪退 `0x91845f` | 早期实验把单人 `AntStateAsset` 直接塞进 `mp_amiens` 导致 `0xc0000005`，发布版已彻底剔除 |

---

## 目录结构

```text
bf1-third-person-offline/
├── 1_安装第三人称.bat            # 零管理员权限安装（mklink /J + /H + xdelta3）
├── 2_启动第三人称.bat            # 以 -dataPath "./ModData/ThirdPerson" 启动离线对局
├── 3_卸载还原.bat                # 先拆联接再删 ModData\ThirdPerson
├── patches/
│   ├── diffs/                    # 137 个 .vcdiff 差分补丁（61,125 B）
│   ├── added/                    # 2 个去重后的新增资源负载（123,914 B）
│   ├── manifest.sha256           # 原版/目标 SHA-256 校验清单
│   ├── patches.tsv               # 安装脚本读取的差分映射表
│   └── added.tsv                 # 安装脚本读取的新增负载映射表
├── tools/
│   ├── xdelta3.exe               # 上游未修改的 xdelta3 3.1.0（GPLv2）
│   └── xdelta3-LICENSE-GPLv2.txt # xdelta3 官方 GPLv2 许可证
├── docs/
│   └── technical-notes.md        # 开发者复现蓝图清单与构建说明
├── LICENSE                       # 本项目脚本与文档（MIT）
├── .gitignore
└── README.md
```

---

## 致谢与许可证

- **核心致谢**：感谢 **MSK 大佬** 开发的 **`bf1offline`**（《战地 1》离线人机版），本项目完全基于其离线启动与生态进行开发与适配。
- **工具致谢**：Frosty Toolsuite / `FrostyMcpPlugin`、`xdelta3 3.1.0`（Joshua MacDonald）。
- **开源许可**：
  - 本仓库原创脚本、文档采用 **MIT License**（见 [LICENSE](./LICENSE)）；
  - `tools/xdelta3.exe` 为未修改的上游二进制工具，采用 **GNU GPLv2**（见 [tools/xdelta3-LICENSE-GPLv2.txt](./tools/xdelta3-LICENSE-GPLv2.txt)）。

## 后续计划（Roadmap）
- [ ] 继续研究引擎底层 `ClientVaultComponent` 与第三人称翻窗/翻越障碍物的触发条件；
- [ ] 评估第三人称防穿墙碰撞臂（参考 `MPSoldier_Spectator_3pCamera` 的 `ArmCollisionCameraTransformerEntityData`）。
