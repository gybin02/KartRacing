# 🏎️ KartRacing - 2D卡丁车竞速游戏

一款基于 SpriteKit + SwiftUI 的 iOS 2D俯视角卡丁车竞速游戏，包含漂移加速、道具系统和AI对手。

## 截图预览

竖屏俯视角 | 极简几何美术风格 | 主菜单/赛道编辑器

## 技术栈

| 技术 | 用途 |
|------|------|
| Swift 5 | 开发语言 |
| SpriteKit | 2D游戏引擎（物理、渲染、碰撞） |
| SwiftUI + SpriteView | UI框架，承载游戏场景和HUD |
| iOS 16+ | 最低系统版本 |
| Xcode 15+ | 开发工具 |

## 游戏特性

- **竖屏俯视角**：单手友好的竖屏设计
- **漂移+氮气加速**：核心竞速机制，漂移分3档（蓝/黄/红）积累boost
- **双模式**：竞速模式（纯技术对决）和道具模式（道具乱斗）
- **AI对手**：2个AI对手，基于waypoint路径跟随，不同难度
- **道具系统**：导弹🚀、香蕉皮🍌、加速瓶⚡
- **赛道编辑器**：可视化网格编辑器，导出JSON格式赛道
- **Tile-based赛道**：草地减速、墙壁碰撞、检查点圈数检测

## 项目结构

```
KartRacing/
├── KartRacingApp.swift          # App入口
├── ContentView.swift            # 根视图（按phase切换页面）
├── Info.plist                   # 竖屏锁定配置
├── Game/
│   ├── GameScene.swift          # 主游戏场景
│   ├── Kart.swift               # 车辆物理（加速/转向/漂移）
│   ├── TrackManager.swift       # 赛道加载渲染
│   ├── AIDriver.swift           # AI路径跟随
│   └── ItemSystem.swift         # 道具系统
├── Models/
│   ├── GameState.swift          # 游戏状态管理
│   └── TrackData.swift          # 赛道数据模型
├── UI/
│   ├── HUDView.swift            # 操控按钮overlay
│   ├── MainMenuView.swift       # 主菜单
│   ├── ResultView.swift         # 完赛结果
│   └── TrackEditorView.swift    # 赛道编辑器
└── Resources/Tracks/
    └── track1.json              # 默认椭圆赛道
```

## 运行方式

1. 用 Xcode 15+ 打开 `KartRacing.xcodeproj`
2. 选择 iPhone 模拟器或真机（iOS 16+）
3. Cmd + R 运行

## 操控说明

```
┌──────────────────┐
│                  │
│   赛道俯视角      │
│                  │
├──────────────────┤
│ ◀︎  ▲  ▶︎  D  🎯 │
│ 左 加 右 漂 道  │
│ 转 速 转 移 具  │
└──────────────────┘
```

- **◀︎ / ▶︎**：左转/右转
- **▲**：长按加速
- **D**：长按+转向触发漂移，松开释放氮气boost
- **🎯**：使用当前道具

## 赛道编辑

1. 主菜单选择"赛道编辑"
2. 选择瓦片类型（道路/草地/墙壁/起点/道具点）
3. 在网格上点击或拖动绘制
4. 点击"导出JSON"保存到Documents目录

## License

MIT
