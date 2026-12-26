# BF1 Third Person Offline（《战地 1》离线纯第三人称 Mod）

> **致谢与声明**：本项目**基于 MSK 大佬的 `bf1offline`（《战地 1》离线版）所开发与适配**。  
> 本仓库**不包含**任何 `bf1offline` 本体、免 DRM 程序（`bf1_no_drm.exe`）、注入/插件 DLL（`dinput8.dll` / `bf1bot.dll`）或 EA/DICE 完整原始游戏资产。仅提供免 Frosty 差分补丁（`xdelta3` `.vcdiff`）、启动/安装/卸载批处理脚本及技术文档。

- **当前版本**：`v0.1.0`（纯第三人称定版首发，零单人资产注入、零额外功能干扰）
- **适用范围**：仅限离线人机对局（**严禁**用于官方联机服务器；切回官方联机请先卸载并按 `bf1offline` 说明还原）
- **核心特点**：
  - 玩家**无需安装 Frosty Editor 或 Frosty Mod Manager**；
  - 默认按 **`C`** 键实时切换第一人称 / 第三人称；
  - 安装脚本采用 `mklink /H`（硬链接）+ `mklink /J`（目录联接）+ `xdelta3` 差分合成，**无需管理员权限、不修改任何原版游戏文件**；
  - 整个补丁负载仅约 **`0.17 MB`**（137 份 `.vcdiff` 差分约 `0.06 MB` + 2 个去重编译负载约 `117 KB`）。

---

## 快速安装与使用（玩家向）

### 前置条件
- 已安装正版《战地 1》并自行配置好 **MSK 大佬的 `bf1offline`**（游戏根目录存在 `bf1_no_drm.exe`、`Data\`、`Patch\`）；
- 游戏目录位于 **NTFS** 分区（硬链接要求）。

### 使用步骤
1. 将本仓库完整内容（或 Release 压缩包）解压到《战地 1》游戏根目录（与 `bf1.exe`、`bf1_no_drm.exe` 同级）。
2. 双击 **`1_安装第三人称.bat`**：
   - 自动创建 `ModData\ThirdPerson\`（`Data`/`Update` 走目录联接，未修改的 `Patch\` 文件走硬链接）；
   - 使用 `tools\xdelta3.exe` 合成 137 个差异文件并写入新增负载。
3. 双击 **`2_启动第三人称.bat`**：
   - 自动以 `bf1_no_drm.exe -dataPath "./ModData/ThirdPerson"` 启动离线对局。
4. 局内操作：
   - 按 **`C`** 键切换 **1P ↔ 3P**；
   - 阵亡或离开载体时自动释放第三人称相机并切回第一人称。
5. 卸载还原：双击 **`3_卸载还原.bat`**（先安全拆除 `Data`/`Update` 目录联接，再删除 `ModData\ThirdPerson\`，原版文件零改动）。

> *备选方式*：若你本身已装 Frosty Mod Manager，也可直接使用 Release 中附带的 `.fbmod`（如已上传）加载。

---

## 已知问题（`v0.1.0`，先发可用版，后续持续修复）

1. **翻窗及普通翻越障碍物失败**（高优先级）：
   - 在第三人称模式下，不仅翻越窗户会失败（扒窗后退回室内），**普通的翻越障碍物（如矮墙、掩体）也无法正常完成**；
   - **当前临时解决办法**：需要翻窗或翻越障碍物前，请先按 **`C`** 切回第一人称，翻过后再按 **`C`** 切回第三人称。
2. **A/D 左右横移时人物模型轻微掉帧/抖动**：
   - 前后移动（`W`/`S`）与转视角基本正常，但**按 `A`/`D` 左右横移时，人物模型会出现轻微的掉帧/抖动感**；
   - 推测与相机位置跟随机体横向模拟 tick 更新节拍或 `FrameInterpolatedTransformData` 插值域有关，后续版本继续排查。

---

## 实现路径（从原理到免 Frosty 发布）

本项目只修改了 **2 个全局 EBX 资产**，不新增独立顶层资产、不注入任何进程、不改写任何原版文件：

- `Gameplay/Characters/Soldiers/MpSoldier`（`9697f666-aff6-4035-ac81-148ac0e840f3`）
- `Gameplay/Characters/Soldiers/MPSoldier_AnimationPrefab`（`69dd9061-b034-11e3-ba61-919046b35198`）

### 1. 相机数据流（Yaw + Pitch 全跟随、180° 朝向修正、插值去抖）

```text
MpSoldier
 └─ AimEntityData[10].AimTransform (0x3C6C4A0C, Client, Interface, flags=0x12)
      │  (PC[412]: 眼部原点、完整水平偏航+垂直俯仰、+Z 朝前、无自反馈回环)
      ▼
MPSoldier_AnimationPrefab
 └─ InterfaceDescriptorData.SoldierWorldTransform (FieldAccessType_Target)
      └─ TransformMultiplierEntityData (In2)
           │  In1 = (-180/0/-180) (1/1/1) (0/0.25/-3)
           │  (绕 Y 轴旋转 180° 对齐 CameraEntityData 默认 -Z 视线，后移 3m、抬高 0.25m)
           ▼
         FrameInterpolatedTransformData (client_property=true)
           │  (将模拟 tick 矩阵插值到高帧率渲染)
           ▼
         CameraEntityData (Priority=100, AutoExposure, FocalLength=35)
```

### 2. 按键切换与本地玩家过滤（防 64 人机抢镜头）

```text
PlayerEntryComponentData (进入事件 0x7c548163)
 └─ LocalPlayerFilterEntityData.Out  ──▶  PlayerInputTriggerEntityData (C 键, -139230237) Enable
                                             └─ OnTrigger ──▶ BoolEntityData.Toggle
                                                                └─ CompareBoolEntityData
                                                                     ├─ OnTrue  ──▶ CameraEntityData.TakeControl
                                                                     └─ OnFalse ──▶ CameraEntityData.ReleaseControl
退出/阵亡接口事件 (0x237a39a8) ──▶ Trigger.Disable + BoolEntityData.SetFalse
```

### 3. 免 Frosty 分发原理

1. 由 Frosty Editor 基于干净工程 `bf1_3p_release_clean.fbproject` 构建 `ModData\Editor\patch\`；
2. 逐文件对比游戏原版 `Patch\` 目录：
   - **137 个改动文件**（原约 `376.92 MB` → 改后 `340.27 MB`）使用 `xdelta3 -e -9` 生成 `.vcdiff` 差分（合计仅约 **`0.06 MB`**），并逐个执行反向还原 + SHA256 100% 校验；
   - **36 个新增 `.cas` 文件**经 SHA256 去重后合并为 **2 个小负载**（`mp_payload.cas` `97,740 B` + `sp_payload.cas` `22,398 B`，合计 **`117.32 KB`**）；
3. 玩家侧 `1_安装第三人称.bat` 通过 `mklink /J`、`mklink /H` 和 `xdelta3 -d` 在本地 `ModData\ThirdPerson\` 无痛合成完整数据目录，再用 `-dataPath "./ModData/ThirdPerson"` 启动 `bf1_no_drm.exe`。

### 4. 开发与排查踩坑复盘

| 问题 | 现象 | 实测根因与结论 |
| --- | --- | --- |
| `EyeTransform` 无俯仰 | 上下转视角时 3P 不跟随 | `SoldierEntityData.EyeTransform`（`0x4EEBE090`）仅含水平 Yaw，改接 `AimEntityData[10].AimTransform`（`0x3C6C4A0C`）解决 |
| `CurrentCameraTransform` 飞天 | 开启 3P 后镜头直飞高空 | `0x191DBE19` 读取当前激活视口相机本身，接回 `CameraEntityData` 形成每帧累加自反馈回环 |
| 镜头反拍正脸 | 视角朝后、`WASD` 全反 | `AimTransform` 前方 `+Z`，`CameraEntityData` 看向 `-Z`，需绕 Y 轴旋转 `180°`（`In1` 矩阵） |
| 64 个 AI 抢相机 | 按 `C` 后随机跳到别人身上 | 必须接 `LocalPlayerFilterEntityData.Out`，不能用全场触发的 `LocalPlayerEventEntityData` |
| 转视角人物掉帧 | 高帧率转镜明显抖动 | 插入 `FrameInterpolatedTransformData` 后转向显著改善（**但 A/D 横移仍残留轻微掉帧，已列入已知问题**） |
| 翻窗自动切 1P（`IsVaulting`） | 镜头闪回 1P 但仍扒窗失败 | 实机视频证实 `VaultComponentData.IsVaulting`（`0x74d764c5`）在按空格 `T=0` 检测帧之后才置 `true`，错过了初始视线检测帧 |
| `AuthoritativeEyePosition = false` | 1P 穿入头颈模型/开镜遮挡 | 单变量实测产生严重 1P 回归，已回退为 `true` 并彻底拆除临时门控节点 |
| 单人 `AssetBank` 注入 | 加载亚眠必闪退 `0x91845f` | 早期实验将单人 `crashedplaneencounter_win32_antstate` 直接加入 `mp_amiens` 导致 `0xc0000005`（3/3 可复现），发布版已彻底剔除 |

---

## 目录结构

```text
bf1-third-person-offline/
├── 1_安装第三人称.bat            # 零管理员权限安装（mklink /J + /H + xdelta3）
├── 2_启动第三人称.bat            # 调用玩家本地 bf1_no_drm.exe -dataPath 启动
├── 3_卸载还原.bat                # 先拆联接再删 ModData\ThirdPerson
├── patches/
│   ├── diffs/                    # 137 个 .vcdiff 差分补丁（合计约 0.06 MB）
│   ├── added/                    # 2 个去重后的新增资源负载（117.32 KB）
│   ├── manifest.sha256           # 原版/目标 SHA256 校验清单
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
- [ ] 排查并修复第三人称下翻窗及普通翻越障碍物失败问题（计划研究 `T=0` 检测帧前释放或翻越检测相机来源）；
- [ ] 排查并修复 A/D 左右横移时的人物模型轻微掉帧/抖动；
- [ ] 评估第三人称防穿墙碰撞臂（参考 `MPSoldier_Spectator_3pCamera` 的 `ArmCollisionCameraTransformerEntityData`）。
