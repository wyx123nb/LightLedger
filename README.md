# 轻账本 LightLedger

轻账本是用 ArkTS 和 ArkUI 开发的手机记账应用，采用 Stage 模型，适配 HarmonyOS 6.0.0（API 20）。

记账时可以附上票据图片，也能把外币换算成人民币填入金额栏。账单和票据都保存在本机，离线同样可以记账、搜索和查看统计。只有获取或更新汇率时需要联网，无需配置 API 密钥。

## 应用预览

| 账单与预算 | 票据预览示例 | 分类统计 | 外币换算 |
| :---: | :---: | :---: | :---: |
| [<img src="docs/images/home.png" width="200" alt="账单首页的月度收支、预算进度和每日明细">](docs/images/home.png) | [<img src="docs/images/bill-detail.png" width="200" alt="账单详情中的示例票据和保存至图库按钮">](docs/images/bill-detail.png) | [<img src="docs/images/statistics.png" width="200" alt="月度支出占比环形图和分类排行">](docs/images/statistics.png) | [<img src="docs/images/currency-convert.png" width="200" alt="日元折算为人民币后可填入记账页">](docs/images/currency-convert.png) |

## 主要功能

| 页签与源码 | 功能说明 |
| --- | --- |
| [账单](features/bill/src/main/ets/) | 按月查看收入、支出、结余和预算进度，超支时进度条变红。明细按天分组，支持新增、编辑和删除账单，可附带票据图片（内置示例、相册或拍照），也能按备注或分类名搜索并按收支类型筛选。 |
| [统计](features/statistics/src/main/ets/) | 按月份和收支类型查看分类占比，环形图和排行单列前 8 类，其余合并为「其余分类」。下方用 Canvas 折线图显示每日趋势。 |
| [汇率](features/exchange/src/main/ets/) | 输入人民币金额可查看最多 12 种外币的换算结果，支持下拉刷新，离线或请求失败时可继续使用本地缓存。记账时点「外币换算」，输入外币金额后点「填入金额」，折算后的人民币金额会回填到表单。 |
| [我的](features/mine/src/main/ets/) | 查看账单总数，设置每月预算、隐藏金额或清空全部数据。「演示工具」里可以导入示例数据、模拟网络异常和清除汇率缓存。 |

## 快速开始

### 开发环境

需要 [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/resources/) 6.0.0、配套的 HarmonyOS Release SDK（API 20）和手机模拟器（开发时使用 Mate 70 Pro）。项目无第三方依赖，也无需部署后端。

### 运行项目

```sh
git clone https://github.com/wyx123nb/LightLedger.git
```

1. 在 DevEco Studio 中点击 **Open**，打开 `LightLedger` 根目录，等待本地依赖安装和工程同步完成。
2. 打开 **Tools → Device Manager → Local Emulator**，启动[手机模拟器](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-run-emulator)。
3. 在工具栏选择运行模块 `default` 和已启动的模拟器，点击 **Run**。应用默认打开「账单」页，首次安装时账本为空。

如需快速体验，可在「我的 → 演示工具 → 导入示例数据」中添加 40 笔示例账单（本月和上月各 20 笔），应用会记录导入状态，避免重复导入。这些账单会计入收支和统计，无法单独批量撤销。

## 项目架构

### 模块依赖

工程分为三层，共 1 个 HAP 和 5 个 HAR。箭头指向被依赖的模块，虚线表示入口模块也直接依赖公共模块。

```mermaid
flowchart TB
    app("产品入口层 · HAP<br/>product/default")

    bill("账单与票据<br/>features/bill")
    stats("统计<br/>features/statistics")
    exchange("汇率<br/>features/exchange")
    mine("我的<br/>features/mine")

    base("公共能力层 · HAR<br/>commons/base")

    app --> bill & stats
    app -.-> base
    app --> exchange & mine
    bill & stats & exchange & mine --> base
```

应用从 [EntryAbility](product/default/src/main/ets/entryability/EntryAbility.ets) 启动并加载首页 [Index.ets](product/default/src/main/ets/pages/Index.ets)。四个页签共用首页，加上账单编辑、账单详情、搜索和外币换算，共有 [5 个路由页面](product/default/src/main/resources/base/profile/main_pages.json)。各功能模块复用[公共模块](commons/base/src/main/ets/)的数据层、工具和通用组件。模块间通过路由传参，用 `AppStorage` 共享状态，并由 Emitter 通知数据或设置变化。

<details>
<summary>项目目录与源码位置</summary>

```text
LightLedger/
├── commons/base/               公共模块（@ohos/base）
│   ├── Index.ets               公共接口
│   └── src/main/ets/           常量、模型、数据库、工具及公共组件
├── features/
│   ├── bill/                   账单与票据（@ohos/bill）
│   ├── statistics/             统计（@ohos/statistics）
│   ├── exchange/               汇率（@ohos/exchange）
│   └── mine/                   我的（@ohos/mine）
└── product/default/src/main/
    ├── ets/                    应用入口与路由页面
    ├── resources/              应用资源与页面配置
    └── module.json5            入口模块、设备类型与权限声明
```

各功能模块的 `src/main/ets/` 下都有 `view/` 和 `viewmodel/`，按需包含 `model/` 和 `constants/`。

</details>

### 数据存储

| 存储方式 | 保存内容 |
| --- | --- |
| [关系型数据库](commons/base/src/main/ets/database/tables/BillTable.ets) | 账单记录，金额以分为单位，并保存票据图片文件名 |
| [首选项](commons/base/src/main/ets/constants/CommonConstants.ets) | 每月预算、隐藏金额设置、汇率缓存、示例导入标记和已保存的换算币种 |
| [应用本地文件](commons/base/src/main/ets/utils/FileUtil.ets) | 票据图片，存放在应用文件目录的 `receipts/` 下 |

## 权限与数据说明

### 系统权限

[入口模块](product/default/src/main/module.json5)声明了两项权限。

| 权限 | 用途 | 授权方式 |
| --- | --- | --- |
| `ohos.permission.CAMERA` | 拍摄票据 | 点击「拍照」时申请，未获授权时会说明原因并提供「去设置」入口。 |
| `ohos.permission.INTERNET` | 请求汇率 | 系统授权，无需弹窗。 |

从相册选图调用系统照片选择器，保存票据到相册使用系统安全控件 `SaveButton`，应用未申请相册读写权限。

### 隐私与数据清理

- 「隐藏金额」只遮挡账单、统计和预算展示区的金额，不影响输入框、汇率与外币换算页、备注和票据原图。
- 删除单笔账单会一并清理关联的本地票据。「清空全部数据」会清除全部账单、应用内票据、每月预算和示例导入状态，保留隐藏金额等设置和汇率缓存。这两种操作都不影响已保存到系统相册的副本。

## 汇率数据来源

汇率数据来自 Exchange Rate API 的免费接口 `https://open.er-api.com/v6/latest/CNY`。按使用条款，应用内保留以下署名：

> Rates By Exchange Rate API
> <https://www.exchangerate-api.com>

## 作者信息

- 班级：25软工创新班
- 姓名：吴远轩
- 学号：20254002020
