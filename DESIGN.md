# 🎮 KartRacing 玩法设计与逻辑实现

## 1. 游戏概述

2D俯视角卡丁车竞速游戏，核心体验：**漂移攒氮气 → 释放加速 → 超越对手**。

竖屏设计，单手可操作，兼顾休闲（道具模式）和竞技（竞速模式）。

---

## 2. 架构设计

```
┌─────────────────────────────────────────────┐
│  SwiftUI Layer                               │
│  ┌──────────┐ ┌──────┐ ┌────────┐ ┌──────┐ │
│  │MainMenu  │ │ HUD  │ │Result  │ │Editor│ │
│  └──────────┘ └──────┘ └────────┘ └──────┘ │
├─────────────────────────────────────────────┤
│  GameState (ObservableObject)                │
│  phase | input | mode | currentItem          │
├─────────────────────────────────────────────┤
│  SpriteKit Layer (GameScene)                 │
│  ┌──────┐ ┌──────────┐ ┌────────┐ ┌──────┐ │
│  │ Kart │ │TrackMgr  │ │AIDriver│ │Items │ │
│  └──────┘ └──────────┘ └────────┘ └──────┘ │
└─────────────────────────────────────────────┘
```

**数据流：**
- HUD按钮 → GameState(input) → GameScene.update() → Kart.update()
- GameScene → GameState(phase/raceTime) → SwiftUI视图切换

---

## 3. 车辆物理模型

### 3.1 核心参数

| 参数 | 值 | 说明 |
|------|------|------|
| maxSpeed | 300 | 最大速度(pt/s) |
| acceleration | 600 | 加速力 |
| steeringSpeed | 4.0 | 转向角速度(rad/s) |
| linearDrag | 0.96 | 每帧速度衰减系数 |
| lateralGrip | 0.9 | 侧向摩擦(正常) |
| lateralGrip(drift) | 0.75 | 侧向摩擦(漂移) |

### 3.2 移动逻辑（每帧）

```swift
// 1. 转向（只在有速度时生效）
if speed > 10 { zRotation += steer * steeringSpeed * dt }

// 2. 加速（沿车头方向施加力）
if throttle {
    let dir = CGVector(dx: -sin(zRotation), dy: cos(zRotation))
    velocity += dir * acceleration * dt
}

// 3. 速度限制
velocity = clamp(velocity, maxSpeed * speedMultiplier)

// 4. 侧向摩擦（杀掉横向分量）
velocity = forward * forwardSpeed + right * lateralSpeed * lateralGrip

// 5. 阻力衰减
velocity *= linearDrag

// 6. 应用位移
position += velocity * dt
```

**关键设计决策：** 不使用SpriteKit物理引擎驱动移动，手动管理velocity和position。SpriteKit物理体仅用于碰撞检测（墙壁阻挡）。

### 3.3 草地减速

检测车辆当前所在瓦片类型：
- 道路：`speedMultiplier = 1.0`
- 草地：`speedMultiplier = 0.5`（最大速度减半）

---

## 4. 漂移系统

### 4.1 触发条件

```
漂移触发 = 按住D键 AND |转向输入| > 0 AND 当前速度 > 50
```

### 4.2 漂移物理

漂移状态下：
- `lateralGrip` 从 0.9 降至 0.75 → 车辆侧滑
- `steeringSpeed` × 1.4 → 更灵敏的转向
- 车头方向 ≠ 速度方向 → 产生漂移角

### 4.3 氮气积累（3档）

| 档位 | 漂移时间 | boost力度 | 颜色 |
|------|---------|----------|------|
| 蓝 | > 0.5s | 400 | cyan |
| 黄 | > 1.2s | 700 | yellow |
| 红 | > 2.0s | 1000 | red |

### 4.4 释放boost

松开漂移键时：
```swift
let dir = forward direction
velocity += dir * boostLevel.boostForce
```

boost可以让速度暂时超过maxSpeed（会被下一帧的drag逐渐拉回）。

### 4.5 视觉反馈

- 后轮位置两个SKShapeNode圆点
- 颜色随档位变化（蓝→黄→红）
- 漂移中alpha=1，非漂移alpha=0

---

## 5. 赛道系统

### 5.1 Tile-based地图

- 网格大小：30×40 tiles
- 每个tile：64×64 pt
- 赛道总尺寸：1920×2560 pt

### 5.2 瓦片类型

| 类型 | rawValue | 颜色 | 物理 |
|------|---------|------|------|
| grass | 0 | 绿色 | 减速区 |
| road | 1 | 灰色 | 正常行驶 |
| wall | 2 | 棕色 | 静态碰撞体 |
| start | 3 | 浅灰 | 起点标记 |
| itemBox | 4 | 黄色 | 道具盒位置 |

### 5.3 赛道JSON格式

```json
{
  "width": 30,
  "height": 40,
  "tileSize": 64,
  "tiles": [[0,0,2,1,1,1,2,0,0,...], ...],
  "startPosition": [15, 34],
  "startAngle": 90.0,
  "checkpoints": [[15,8], [5,20], [15,31], [25,20]],
  "waypoints": [[960.0, 512.0], ...]
}
```

### 5.4 坐标系转换

SpriteKit Y轴向上，JSON中row=0在顶部：
```swift
tilePosition(col, row) = (col * 64 + 32, (height-1-row) * 64 + 32)
```

---

## 6. 检查点与圈数系统

### 6.1 设计

- 赛道上4个不可见检查点（SKNode + physicsBody）
- `categoryBitMask = 0x4`，`contactTestBitMask = 0x1`（与kart接触）
- 必须按顺序(0→1→2→3)通过才算有效

### 6.2 逻辑

```
nextCheckpoint = 0
当碰到checkpoint_N:
  if N == nextCheckpoint:
    nextCheckpoint++
    if nextCheckpoint >= 总数:
      nextCheckpoint = 0
      currentLap++
      if currentLap >= 3: 比赛结束
```

**防作弊：** 必须按顺序通过所有检查点，倒着跑不计圈。

---

## 7. AI对手

### 7.1 路径跟随

AI使用预定义的waypoints序列（24个点均匀分布在赛道中线）：

```swift
let target = waypoints[currentIndex]
let angleDiff = atan2(-dx, dy) - kart.zRotation  // 期望角度差
let steer = clamp(angleDiff * 2, -1...1)          // P控制器
```

当距离目标点 < 60pt 时切换到下一个waypoint。

### 7.2 弯道减速

```swift
turnFactor = 1.0 - min(|angleDiff| / π, 0.6)
kart.speedMultiplier = turnFactor
```

转弯角度越大，速度越低 → 模拟减速入弯。

### 7.3 难度配置

| AI | 颜色 | difficulty | 效果 |
|----|------|-----------|------|
| AI-1 | 红色 | 0.85 | 较快 |
| AI-2 | 橙色 | 0.75 | 中等 |

difficulty 影响转向灵敏度和最大速度。

---

## 8. 道具系统

### 8.1 道具盒

- 放置在waypoints上（每隔4个点放一个）
- `categoryBitMask = 0x8`
- 拾取后变半透明，5秒后刷新
- 碰撞时随机给予一个道具

### 8.2 道具类型

| 道具 | 图标 | 效果 | 实现 |
|------|------|------|------|
| 导弹 | 🚀 | 向前发射，命中对手旋转停顿 | SKSpriteNode, velocity=500, 3秒后消失 |
| 香蕉皮 | 🍌 | 放置身后，踩到打滑 | 静态body, contactTest |
| 加速瓶 | ⚡ | 立即获得500力度boost | 直接改velocity |

### 8.3 被命中效果

```swift
func hitKart(_ kart: Kart) {
    kart.velocity = .zero          // 停止
    kart.run(rotate(4π, 1s))       // 旋转1秒
}
```

### 8.4 碰撞位掩码分配

| 对象 | category | collision | contact |
|------|---------|-----------|---------|
| Kart | 0x1 | 0x2(wall) | 0x4(cp)+0x8(item)+0x10(missile)+0x20(banana) |
| Wall | 0x2 | - | - |
| Checkpoint | 0x4 | 0 | 0x1 |
| ItemBox | 0x8 | 0 | 0x1 |
| Missile | 0x10 | 0x2 | 0x1 |
| Banana | 0x20 | 0 | 0x1 |

---

## 9. 游戏流程

```
┌──────┐     ┌──────────┐     ┌─────────┐     ┌────────┐
│ Menu │ ──→ │Countdown │ ──→ │ Racing  │ ──→ │ Result │
│      │     │ 3-2-1-GO │     │         │     │        │
└──────┘     └──────────┘     └─────────┘     └────────┘
   ↑                                               │
   └───────────────────────────────────────────────┘
```

### 9.1 状态管理

`GameState.phase` 驱动视图切换：
- `.menu` → MainMenuView
- `.countdown` / `.racing` → SpriteView + HUDView
- `.finished` → ResultView
- `.editor` → TrackEditorView

### 9.2 倒计时

SKAction序列在GameScene中执行：
```
[显示"3"] → [等1s] → [显示"2"] → [等1s] → [显示"1"] → [等1s] → [显示"GO!"] → [开始]
```

倒计时期间 `countdownActive = true`，update()中不处理输入。

---

## 10. 赛道编辑器

### 10.1 功能

- 30×40网格，SwiftUI Canvas渲染
- DragGesture支持点击和拖动绘制
- 5种瓦片类型选择
- 导出为JSON（保存到Documents目录）

### 10.2 导出逻辑

自动生成：
- `startPosition`：从tiles中找到start类型瓦片
- `checkpoints`：基于startPosition偏移生成4个点
- `waypoints`：基于start生成圆形路径（简化，需手动优化）

---

## 11. 关键设计决策

| 决策 | 原因 |
|------|------|
| 自定义物理而非SKPhysicsBody驱动 | 卡丁车物理需要精确控制侧向摩擦和漂移感，SKPhysics不够灵活 |
| SwiftUI HUD而非SKNode HUD | SwiftUI按钮更容易处理多点触控和状态绑定 |
| Tile-based而非Path-based赛道 | 简单直观，易于编辑器实现，足够验证玩法 |
| 竖屏设计 | 单手操作友好，适合移动端竞速的碎片化体验 |
| 极简图形先行 | 快速验证核心玩法手感，后续再换美术资源 |

---

## 12. 性能考量

- 赛道1200个tile节点（30×40），SpriteKit可轻松处理
- AI每帧只做角度计算和力施加，无寻路开销
- 道具和粒子数量有限，不会造成性能瓶颈
- SKCameraNode只渲染屏幕可见区域
