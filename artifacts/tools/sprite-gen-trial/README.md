# sprite-gen 安装与本地验证

安装版本：3.4.0；源仓库 https://github.com/aldegad/sprite-gen ；提交 `dddcc1013f7b5587a5eabd8609a5b42dd8aa7c26`。

安装目录：`C:\Users\USER\.codex\skills\sprite-gen`。独立 Python 3.13 环境，Pillow 12.3.0、NumPy 2.5.4；依赖检查通过。视频工具为 FFmpeg 9.0.2 和 libwebp 1.6.0。Windows 入口是该目录中的 `run-sprite-gen.ps1`。

本次使用仓库自带 `docs/assets/attack-slime.gif`，没有调用 AI 生成或付费接口。先将已有动画编码为绿幕 MP4，再调用原生 `video-frames` 和 `video-loop`。结果在 `run-green`：84 帧透明 RGBA 输入，自动识别 28 帧 / 1.12 秒循环，输出 GIF、WebP、PNG 条带与参数；透明度与时长验证通过。

早期紫色背景试跑在 `run`，触发主体紫色材质提示；最终用绿色背景重新处理，消除了该提示。源动画未修改。这里验证的是本地处理流程，不代表已经验证云端图生视频质量。

复现（指定新的空输出目录）：

```powershell
& 'F:\the FIRST\flying_garden\artifacts\tools\sprite-gen-trial\run-local-example.ps1' -OutputDirectory 'F:\the FIRST\flying_garden\artifacts\tools\sprite-gen-trial\rerun'
```

Grok/xAI 生成尚未配置。本次未安装用于步行、跑步修复的可选 RIFE 模型。
