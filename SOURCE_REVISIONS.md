# Pinned upstream revisions

The build helper checks out these exact revisions:

| Component | Repository | Revision |
| --- | --- | --- |
| Xiaomi kernel (`lavender-q-oss`) | https://github.com/MiCode/Xiaomi_Kernel_OpenSource | `b16ba644a26986cc4cc3cf526eb497b9fa91a043` |
| AArch64 GCC 4.9 | https://github.com/LineageOS/android_prebuilts_gcc_linux-x86_aarch64_aarch64-linux-android-4.9 | `a61b4b9ea2a5098dbf113999526978aec683753b` |
| ARM32 GCC 4.9 | https://github.com/LineageOS/android_prebuilts_gcc_linux-x86_arm_arm-linux-androideabi-4.9 | `0e7d16580dd5fb78734174d56887f1e681d0ee4a` |

Versions used during device validation:

| Project | Revision |
| --- | --- |
| Droidspaces-OSS | `1890424779e46c1f3ced182191af28eea7be8c46` (v6.4.5) |
| APatch | `876fa2488e6eb67c01de8f67295d590286cf946c` |

The latter two repositories are references only and are not cloned by the kernel build helper.
