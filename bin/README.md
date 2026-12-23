# bin

可执行程序作为 Release 附件发布：`bbms.gz`（gzip 压缩的 linux/amd64 单文件程序，解压后 97,288,352 字节）。

- 下载地址：https://github.com/bbemby/bbms/releases/download/v1.10.0/bbms.gz
- 压缩包大小：45401692 字节
- 压缩包 SHA-256：`66f10d5012d29bd5fb497c75121599374fd194838b75f1796aa0c8c1b11f994d`
- 解压后 SHA-256：`ff10f7578f7c823d810a6fd39f580e5f866271cb189341f35851844786bcc9ee`

`Dockerfile` 通过 `ADD` 直接拉取该附件；常规部署请直接使用 GHCR 镜像或离线镜像归档。
