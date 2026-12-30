# 依赖与 GitHub 发布清单

## 依赖决策

- [Lovely](https://github.com/ethangreen-dev/lovely-injector) 提供加载能力，建议用户从上游单独安装。
- [Divvy Simulation](https://github.com/DivvyCr/Balatro-Simulation/tree/271fa1bba35815fcd9b2cad4cb35976fe07376c6) 是首选算分库。构建脚本已锁定该提交。兼容范围以实际测试记录为准。
- [Divvy Preview](https://github.com/DivvyCr/Balatro-Preview/tree/9974ae4d3a03b41ab384da0753896a344e4fee14) 用于参考界面刷新逻辑。[Best Hand](https://github.com/JCMexplains/balatro-best-hand) 用于比较推荐算法。暂不引入额外加载器。
- 构建时从锁定提交引入算分库。已采用 GPL-3.0，发行包包含授权、源码和构建脚本。若改编或分发上游代码，逐项核实授权、保留版权与许可声明，按许可证提供相应源码与改动说明。

## 从本地到首个公开版本

1. 已有 GitHub 仓库，使用 main 分支按可验证功能提交。发布前确认账户、仓库可见性与提交邮箱。当前构建产物为 `dist/BalatroHandAdvisor-core-alpha.zip`，旧版 `local-setup.ps1` 仍绑定 v0.37.0-alpha，不用于安装当前版本。
2. 检查 git ls-files 和提交历史，排除密钥、个人路径、存档、日志、游戏资源、可执行文件和本地测试数据。补齐中文安装、卸载、快捷键、限制及兼容性说明。
3. 推送前运行 Lua 语法检查与测试。之后用 GitHub Actions 在干净环境中运行不依赖游戏本体的单元测试。实际游戏结算另行手工验证。
4. 通过安装、回退和结算对照后，核对 README、设置页、日志版本、安装脚本和 ZIP 文件名，再按实际发布版本打标签。用文件白名单打包 MOD、文档和授权文件。解压到干净目录验证结构，再通过 GitHub Releases 提供 ZIP、校验值和已知问题。

## 公平模式发布前检查（待实施）

- [ ] 通过 [开发计划](PLAN.md) 的暗牌信息隔离、合法动作和接管测试，记录实际覆盖的 Boss。
- [ ] 用旧版和候选版做同种子对照，分别列出异常停机、正常失败和过关，结果写入 [实战复盘](PLAYTEST.md)。
- [ ] 核实手动预览与 F10 的边界，抽查决策日志无暗牌身份、真实牌序或随机种子。确认旧日志可正常复盘。
- [ ] 未完成的策略留在计划中。仅将已验证行为写入使用说明，版本号与发布包对应。
