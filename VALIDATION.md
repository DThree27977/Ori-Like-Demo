# 验证记录

此文件保留第一阶段环境验证结果。第二阶段玩家与相机的最新验证见 `PLAYER_VALIDATION.md`。

日期：2026-12-02。

实际使用 Godot 4.3.stable.official.77dcf97d8；图形后端 Vulkan 1.3.277 / Forward+；显卡 NVIDIA GeForce GT 1030。

- `tools/bake.gd` 成功生成并保存两个可编辑场景。
- `tools/verify.gd` 成功实例化场景；输入动作和 HDR 2D 标志正确。
- 测试角色落地在预期高度，跳跃后回到平台，向右移动，越界后重生。
- GPU 实际渲染输出 1280×720 的 `preview.png`。
- 关闭 Glow 后，对静止苔藓边缘取样，RGB 差异总量为 3.78914642333984，开关对照检查通过。
- 最终 GPU 运行日志没有脚本错误或 Shader 编译错误。
- GDScript 使用 Godot 4 的 CharacterBody2D、await、无参数 move_and_slide()。

最终引擎输出：

```text
Godot Engine v4.3.stable.official.77dcf97d8
Vulkan 1.3.277 - Forward+ - NVIDIA GeForce GT 1030
CAPTURE_OK: preview.png (1280, 720)
GLOW_COMPARE_OK: sampled RGB difference = 3.78914642333984
VERIFY_OK: input, HDR flag, floor collision, jump, movement, respawn.
```

第一阶段验证范围是基础氛围与测试地形，后续已加入 Dash 与 Bash，见独立玩家验证记录。未声明在所有 Godot 后续版本、移动设备和其他渲染器上验证。光束是 2D 程序效果，不包含自动遮挡求解。

交付 ZIP 不包含下载用于验证的 Godot 可执行文件、引擎缓存、日志或预览 PNG。项目运行不依赖任何 PNG/JPG/SVG 等外部图像文件。
