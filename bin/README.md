# bin

可执行程序作为 Release 附件发布：`bbms.gz`（gzip 压缩的 linux/amd64 单文件程序，解压后 97,288,352 字节）。

- 下载地址：https://github.com/bbemby/bbms/releases/download/v1.10.0/bbms.gz
- 压缩包大小：45401674 字节
- 压缩包 SHA-256：`cb55da16d3a1389fb982bb92a30276b04ea512ba9ffab3386d214a261685de1d`
- 解压后 SHA-256：`f277e0a7ea3c63c74af51c9e047ad8e27777e17d699ada25eb6b86b0441ceff6`

`Dockerfile` 通过 `ADD` 直接拉取该附件；常规部署请直接使用 GHCR 镜像或离线镜像归档。
