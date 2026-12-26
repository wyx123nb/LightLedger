# 轻账本

轻账本是面向 HarmonyOS 手机的本地记账应用，账单、预算和票据照片都保存在本机。主要功能包括按月查看收支与预算进度、分类统计、票据管理，以及记账时把外币折算成人民币入账。

<p align="center">
  <a href="assets/screenshots/home.png"><img src="assets/screenshots/home.png" alt="账单首页的月度收支和预算进度" width="30%"></a>
  <a href="assets/screenshots/statistics.png"><img src="assets/screenshots/statistics.png" alt="月度支出分类占比和排行" width="30%"></a>
  <a href="assets/screenshots/bill-detail.png"><img src="assets/screenshots/bill-detail.png" alt="25.80 元的牛奶支出和对应小票" width="30%"></a>
</p>

## 在 DevEco Studio 中运行

运行需要 DevEco Studio 6.0.0 和 HarmonyOS 6.0.0 SDK（API 20）。

1. 选择 File > Open，打开包含 `AppScope` 和 `build-profile.json5` 的工程根目录，等依赖安装和同步完成。
2. 在 Tools > Device Manager 中创建或启动一台 API 20 手机模拟器。
3. 在工具栏选中 `default` 和这台模拟器，点击 Run。

工程未预置签名。如果运行时提示缺少签名，进入 File > Project Structure > Project > Signing Configs，勾选 Automatically generate signature 按提示配置即可。

## 使用说明

首次打开时账本为空，点「账单」页右下角的「+」即可记账。顶部汇总所选月份的收支和结余，下方按天列出明细，点开任意一条可以查看票据、编辑或删除。跨月搜索按备注或分类匹配，最多显示最近 200 条结果。

「统计」页按月份和收支类型展示分类占比、排行与每日趋势。想快速看到统计效果，可以在「我的」>「演示工具」里点「导入示例数据」，写入 40 笔示例账单（本月和上月各 20 笔）。示例数据只能导入一次，手动逐笔删完账单也不能重新导入；只有执行「清空全部数据」才会重置，同时会删掉全部账单（包括自己记的）和预算。

在「我的」里设置「每月预算」后，各月共用同一额度，账单页按所选月份的支出计算预算进度。开启「隐藏金额」后，收入、支出、结余和预算都会显示为星号，备注和票据图片里的数字不受影响；编辑账单、设置预算和换算外币时，输入框照常显示实际金额。

「汇率」页支持把人民币换算成 12 种外币。记外币收支时，在记账页点「外币换算」，选好币种并输入金额，点「填入金额」会把折算后的人民币带回表单，直接返回则保留原值。

## 工程架构

工程基于 ArkTS、ArkUI 和 Stage 模型，分为入口层、业务层和公共层共六个模块。[入口模块](product/default/oh-package.json5)（HAP）依赖全部五个 HAR 模块，四个业务模块彼此独立，只依赖公共层 `commons/base`（箭头方向表示依赖关系）。

```mermaid
flowchart TB
    App["product/default<br/>入口层（HAP）<br/>EntryAbility 和 5 个路由页面<br/>应用资源和设备测试"]

    subgraph Features["业务层（4 个 HAR）"]
        Bill["features/bill<br/>账单与票据"]
        Stats["features/statistics<br/>收支统计"]
        Exchange["features/exchange<br/>汇率与换算"]
        Mine["features/mine<br/>我的"]
    end

    Base["commons/base<br/>公共层（HAR）<br/>常量、数据模型、数据库与数据表<br/>工具类和公共组件"]

    App --> Bill
    App --> Stats
    App --> Exchange
    App --> Mine
    App --> Base
    Bill --> Base
    Stats --> Base
    Exchange --> Base
    Mine --> Base
```

| 层级 | 模块 | 职责 |
|---|---|---|
| 入口 | [`product/default`](product/default/) | `EntryAbility`、页面路由和设备测试 |
| 业务 | [`features/bill`](features/bill/) | 账单列表、记账、详情、搜索和票据管理 |
| 业务 | [`features/statistics`](features/statistics/) | 分类统计和趋势图 |
| 业务 | [`features/exchange`](features/exchange/) | 汇率请求、缓存和换算 |
| 业务 | [`features/mine`](features/mine/) | 预算、隐私设置和数据管理 |
| 公共 | [`commons/base`](commons/base/) | 数据模型、存储、公共组件和系统接口封装 |

在 `product/default` 中，[首页](product/default/src/main/ets/pages/Index.ets)承载四个底部页签，记账、详情、搜索和外币换算各对应一个独立页面，路由注册见[页面配置](product/default/src/main/resources/base/profile/main_pages.json)。

## 实现说明

### 账单和统计

保存或删除账单后，视图模型通过 Emitter 发布 `BILL_CHANGED` 事件，账单页和统计页各自按当前选中的月份重新读取数据。全局状态采用 ArkUI 状态管理 V1，隐藏金额开关通过 `AppStorage` 和 `@StorageLink` 在页面间同步。

金额以分为单位用整数存储和汇总。环形图与分类排行共用[分类统计结果](commons/base/src/main/ets/utils/BillStatUtil.ets)，按金额列出前 8 类，其余合并为「其余分类」。每日趋势图用 `Canvas` 绘制。

### 汇率和换算

首次打开「汇率」页时，本地缓存取回未满 60 分钟就直接沿用，超时再联网更新；下拉列表可手动刷新。请求失败时，有缓存就继续显示上次的汇率和取回时间，没有缓存则显示失败原因和「重试」按钮。

外币换算页只在没有可用缓存时联网；缓存过期后仍可换算已缓存的币种，并在页面上标出取回时间。换算结果四舍五入到分，带回[记账页](product/default/src/main/ets/pages/BillEditPage.ets)时只更新金额，保留已填的分类、日期和备注。同一笔换算结果只会填入一次，切回前台时不会覆盖手动改过的金额。

## 数据存储

| 位置 | 内容 |
|---|---|
| 关系型数据库 `LightLedger.db` | `bill` 表保存账单，`imagePath` 只存票据文件名 |
| 首选项 `LightLedgerStore` | 每月预算、隐藏金额开关、汇率缓存、上次填入金额时选择的币种和示例数据导入标记 |
| 应用沙箱 `files/receipts/` | 票据图片的本地副本，来自相册、相机或示例票据 |

「清空全部数据」会删除全部账单、预算和示例数据导入标记，并尝试清理沙箱里的票据副本；图库照片、隐藏金额开关、汇率缓存以及上次填入金额时选择的币种都会保留。

在「我的」>「演示工具」里点「清除汇率缓存」可单独清空本地缓存。如果此前已经打开过「汇率」页，清除后列表会自动重新加载。

## 权限说明

[`module.json5`](product/default/src/main/module.json5) 声明了两项权限：

- `ohos.permission.CAMERA`：只在选择「拍照」时申请。拒绝后可点「去设置」重新授权，也可以改从相册选图或使用示例票据。
- `ohos.permission.INTERNET`：用于请求汇率接口，由系统自动授予，无需手动确认。

从相册选图调用系统照片选择器，保存至图库通过 `SaveButton` 获取临时授权，无需申请相册读写权限。

如果模拟器没有相机应用，可以先添加示例票据，在账单详情页点「保存至图库」，再从相册选回这张图片演示。真机拍摄尚未验证。

## 在 DevEco Studio 中测试

### 本地单元测试（299 个用例）

在项目树中依次右键点击 [`base`](commons/base/src/test/)、[`bill`](features/bill/src/test/)、[`statistics`](features/statistics/src/test/)、[`exchange`](features/exchange/src/test/) 和 [`mine`](features/mine/src/test/) 的 `src/test` 目录，选择 Run 启动 Local Test，无需连接设备。

用例覆盖金额与日期处理、表单改动判断、图表计算、汇率换算和示例数据生成，依赖见[工程配置](oh-package.json5)。

### 设备测试（46 个用例）

[设备测试](product/default/src/ohosTest/ets/test/)会读写数据库、首选项和票据目录，并通过 UiTest 自动跑一遍新增、查看和删除账单流程。运行前准备一台支持 UiTest 且不含个人数据的专用模拟器，先点开任意输入框完成首次输入法设置。

1. 打开 Run > Edit Configurations，新增一项 Instrument Test 配置，模块选 `default`，测试类型选 ArkTS。
2. 测试范围选 All in Package，单用例超时设为 60 秒，选中这项配置和模拟器点击 Run。
3. 测试结束后，切回 `default` 配置点击 Run 即可正常运行应用。

## 数据来源

汇率数据来自 [ExchangeRate-API 的人民币汇率接口](https://open.er-api.com/v6/latest/CNY)，应用内署名为 [Rates By Exchange Rate API](https://www.exchangerate-api.com)。
