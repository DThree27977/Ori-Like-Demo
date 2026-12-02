# 第二阶段 · 玩家验证

实际引擎：Godot 4.3.stable.official.77dcf97d8。日期：2026-12-02。

## 自动行为测试

运行 `tools/verify_player.gd`，30 项检查通过，退出码0：

- 胶囊尺寸与落地高度、独立场景的相机脚本。
- 平滑加速、限速、地面减速。
- 松键缩短跳跃、二段跳消耗、拒绝第三跳。
- 土狼时间起跳不消耗二段跳。
- 空中跳跃耗尽后，落地前输入缓冲成功起跳。
- 空中冲刺、残影生成、拒绝第二次空中冲刺、落地恢复能力。
- 贴墙限速、持续按向墙壁时仍可向外蹬墙、高速冲刺撞墙不穿透。
- Bash 进入0.08时间倍率、鼠标瞄准、键盘瞄准和箭头可见。
- 松键弹射速度、恢复时间倍率、恢复二段跳与冲刺。
- 目标删除后取消，恢复进入前的0.5倍率。
- 窗口失焦、暂停场景树、释放玩家时恢复时间倍率。
- 相机 trauma 上限、按真实时间衰减。
- 拖尾世界变换保持单位变换，没有跟随角色重复偏移。

输出：`PLAYER_TESTS_COMPLETE: failures=0`。

测试通过输入事件经过真实节点输入分发和 Godot 物理执行，不是只直接调用技能内部函数。模拟鼠标时按 Viewport 的 final transform 转为窗口像素，覆盖缩放转换。Godot 4.3 的 InputEventAction 存在合成动作互相释放问题，因此测试使用 InputEventKey，相关最小诊断已确认。

原有环境的 `tools/verify.gd` 也已更新为真实键盘事件，并再次通过落地、跳跃、移动与重生检查。

## 实际 GPU 渲染

Vulkan 1.3.277 / Forward+ / NVIDIA GeForce GT 1030。

`tools/capture_player.gd` 实际运行完整森林，已输出并检查：

- `player-preview.png`：青白光灵和局部照明。
- `player-bash-aim.png`：慢动作箭头与目标环。
- `player-bash-launch.png`：弹射与扩散光环。
- `player-dash.png`：拖尾与冲刺残影。

最后输出 `PLAYER_GPU_OK: scenes, HDR, particles, Bash, dash rendered.`，GPU 日志没有脚本或 Shader 错误。截图是独立验证产物，游戏没有引用任何截图文件。

无界面测试环境曾输出 Windows 根证书读取提示，未影响离线脚本、物理测试与退出码。最终 GPU 运行没有此提示。

## 验证范围

本次验证覆盖 Godot 4.3 的上述键盘/鼠标和物理行为，没有声称已验证所有后续引擎版本、移动设备或网络多人玩法。玩家本身独立；关卡边界由森林配置，Bash 使用全局 Engine.time_scale。
