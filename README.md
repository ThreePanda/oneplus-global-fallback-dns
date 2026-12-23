# OnePlus Global Fallback DNS

## 实测环境

- 一加 16 国行版（PYB110），ColorOS 17 / Android 17
- 系统版本 `PYB110_17.0.1.201(CN01)`
- SukiSU Ultra v4.3.0-r2，模块 v2.0.0，**支持临时 Root**

## 安装方法

下载模块 ZIP 文件，使用对应的 Root 管理器安装即可。

## 实现原理

国行一加 16 系统中，ColorOS 为 Wi-Fi 和移动数据预设的默认备用 DNS 都是 `114.114.114.114`。在国外使用时，如果系统启用这个备用地址，DNS 查询会发往国内导致访问缓慢。为此，模块只将系统预设的备用地址替换为 Cloudflare 的 `1.1.1.1`，保留路由器和运营商下发的 DNS。

模块用 Root 权限生成两份系统DNS配置副本，通过**只读绑定挂载（bind mount）**将副本挂到原路径。系统访问这两个路径时会优先读取副本，底层原厂文件保持不变。

| 网络 | 挂载路径 | 替换字段 |
| --- | --- | --- |
| Wi-Fi | `/my_region/etc/wifi_network_config.xml` | `NETWORK_DEFAULT_DNS` |
| 移动数据 | `/my_region/etc/cellular_network_config.xml` | `DEFAULT_DNS_SERVER` |


## 回退方法

在 Root 管理器中停用或卸载模块，然后完整重启手机。仅软重启可能保留已有挂载。
