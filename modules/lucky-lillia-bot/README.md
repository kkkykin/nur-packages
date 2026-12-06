# Lucky Lillia Bot（无头）

包 `lucky-lillia-bot` 使用上游发布的 JS、依赖及 WebUI，由 Nix 的 Node.js 24
直接运行。支持 `x86_64-linux` 和 `aarch64-linux`，命令为 `llbot`。

```sh
nix build .#lucky-lillia-bot
# 在一个可写目录中运行，数据保存在当前目录的 data/ 下。
nix run .#lucky-lillia-bot -- --ntqq-mode=direct
```

NixOS 配置：

```nix
{
  imports = [ inputs.nur-packages.nixosModules.lucky-lillia-bot ];

  services.lucky-lillia-bot = {
    enable = true;
    # 可先只启用服务，在 WebUI 中安装和配置插件。
    # 如需启动时自动安装 QQ 登录及 OneBot 11 插件：
    plugins = [
      "@luckylillia-dev/plugin-nt-protocol"
      "@luckylillia-dev/plugin-onebot11"
    ];
    environmentFile = "/run/secrets/lucky-lillia-bot";
    environment.NTQQ_ACCOUNT = "123456789";
  };
}
```

`inputs.nur-packages` 指向 `github:kkkykin/nur-packages`。使用 NUR 模块时，也可
导入 `pkgs.nur.repos.kkkykin.modules.lucky-lillia-bot`。

QQ 登录需要从 <https://auth.luckylillia.com> 获取 Auth Token；运行时密钥文件
使用 systemd 环境文件格式，例如 `AUTH_TOKEN=...`。路径应写成字符串，不要
把 Token 放进 Nix 配置。未配置账号时可通过 WebUI 扫码登录；QQ 官方机器人
使用内置的 QQ Official 插件，无需 NTQQ 协议插件。

服务以 `--ntqq-mode=direct` 启动，不需要 QQ 客户端或显示服务。如果在 WebUI
中首次安装 NTQQ 协议插件，请将登录模式设为纯协议（`direct`）。插件首次
安装需要联网，之后保存在数据目录中；`plugins` 中的插件每次启动都会启用。
OneBot 11、Milky 等适配器的连接地址、端口和 Token 在 WebUI 中配置。

音频转码、SILK 编解码和视频缩略图需要安装并启用
`@luckylillia-dev/plugin-ffmpeg`，也可将它加入 `plugins` 列表。这个插件自带
FFmpeg 原生模块，无需额外安装系统 `ffmpeg`。

默认 WebUI 为 <http://127.0.0.1:3080>。首次打开时设置 WebUI 密码；设置后
密码保存在 `/var/lib/lucky-lillia-bot/data/webui_token.txt`。服务日志：

```sh
journalctl -u lucky-lillia-bot -f
```

远程访问可使用 SSH 转发 `ssh -L 3080:127.0.0.1:3080 <host>`，或设置
`webuiHost` 和 `openFirewall`。`openFirewall` 只开放 `webuiPort`，协议适配器
端口按需通过 `networking.firewall.allowedTCPPorts` 放行。

`dataDir` 默认 `/var/lib/lucky-lillia-bot`，实际配置、插件和登录数据位于其
`data/` 子目录；可直接通过 WebUI 修改并跨重启保留。程序本体更新由 Nix
管理，WebUI 的本体更新功能已禁用。systemd 限制可通过
`systemd.services.lucky-lillia-bot.serviceConfig` 覆盖。
