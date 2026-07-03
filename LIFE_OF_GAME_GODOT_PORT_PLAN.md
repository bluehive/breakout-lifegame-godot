# Life of Game（ブレイクアウト + ライフゲーム） — Godot GDScript 移植計画書

**参照元:** `C:\Users\mevius\Documents\my-project\lifeofgame-racket\breakout-lifeofgame.rkt`（メイン） + `lifeofgame-racket.rkt`（コアロジック）  
**対象プロジェクト:** `C:\Users\mevius\Documents\my-project\my-godot`  
**使用言語:** GDScript  
**作成日:** 2026-07-02  
**ライセンス:** MIT（参照元と同じ）

---

## ✅ 承認済み決定事項（2026-07-02）

ユーザーの回答に基づき、以下の条件で**承認済み**：

- **Q1**: A — Godot 3.x を維持（現在の project.godot 形式のまま。GLES2）
- **Q2**: 代案 — Godotの物理ノード方式を採用
  - Paddle: KinematicBody2D
  - Ball: KinematicBody2D
  - 生存セル（ブロック）: 動的に生成する Area2D（または StaticBody2D） + CollisionShape2D
- **Q3**: v1に控え目な改善を入れる
  - パドルのマウス操作対応（オプション）
  - 簡単な効果音（壁・パドル・ブロックヒット）
  - 改善したタイトル / ゲームオーバー UI
  - ポーズ機能（Pキー）

計画書はこの決定に沿って調整済みです。以降の実装はこの方針で進めます。

---

## ゲーム概要（参照元より）

これは **Breakout / Arkanoid（ブロック崩し）** と **Conwayのライフゲーム（Conway's Game of Life）** を組み合わせたゲームです。

「ブロック」の代わりに、ライフゲームの「生きているセル」が配置されています。

### 基本ゲームプレイ
- グリッド: 横40セル × 縦30セル（WIDTH=40, HEIGHT=30）
- セルサイズ: 24px → 画面サイズ 960×720 px
- 黒い四角 = 生存しているセル（ブロック）
- オレンジ色のパドル（下部、幅150px、高さ15px）
- 赤い四角のボール（16×16px）
- ボールは最初パドルの上にくっついている。**スペースキー**で発射（左右ランダム + 上方向の初速）
- パドル移動: **左右矢印キー** + マウス（Q3で追加）
- ボールは壁・パドル・生存セルに当たって跳ね返る
- 生存セルに当たった場合:
  - 即座にそのセルを破壊（スコア +10）
  - ボールを反射
- 約20フレームごと（60fpsで約320ms）に、グリッド全体でConwayのライフゲームの1世代が進む
- ボールが画面下に落ちるとライフを1失う（初期ライフ3）
- ライフが0になるとゲームオーバー
- **すべてのセルが破壊された場合**、初期配置のグライダー4つを再生成し、ボールをリセット
- 初期配置: 4つのグライダー

### 参照元の技術的特徴
- 完全に手動の物理演算
- 固定時間ステップ風（16ms）

## 本移植の目標

1. ゲームの動作と見た目をできる限り忠実に再現する
2. Godot 3.x らしい読みやすいGDScript
3. 純粋ロジックと物理ノードを適切に分離
4. 調整しやすくする
5. MITライセンス維持 + 控え目な改善（Q3）

## v1での非目標

- オンライン/ハイスコア保存は後回し
- 複雑なステージ構成は不要（グライダー再生成で十分）
- 派手なエフェクトは最小限

## 提案するプロジェクト構成（更新）

```
my-godot/
├── LIFE_OF_GAME_GODOT_PORT_PLAN.md
├── LICENSE
├── README.md
├── project.godot
├── icon.png
├── scenes/
│   ├── Main.tscn
│   ├── Paddle.tscn
│   ├── Ball.tscn
│   ├── LifeCell.tscn
│   └── HUD.tscn
├── scripts/
│   ├── LifeLogic.gd
│   ├── Playfield.gd          # セル管理・ライフ進行・ゲームフロー
│   ├── Paddle.gd
│   ├── Ball.gd
│   ├── LifeCell.gd
│   └── HUD.gd
├── assets/
│   └── sounds/               # 効果音（控えめ追加）
└── default_env.tres
```

## 更新された推奨アーキテクチャ（物理ノード方式）

1. **LifeLogic.gd**（変更なし）
   - 純粋関数のみ（next_generation など）
   - セル状態は Dictionary<Vector2, bool> または Array で管理

2. **Playfield.gd**（Node2D を拡張）
   - 論理的なセル状態を保持
   - LifeCell シーンを動的に add_child / queue_free
   - ライフ進行（20フレームごと）
   - スコア・ライフ管理
   - ゲームオーバー・リスタート処理
   - 音の再生（AudioStreamPlayer）

3. **Paddle.tscn / Paddle.gd**
   - KinematicBody2D + CollisionShape2D（RectangleShape2D）
   - 左右キー + マウス追従（オプション）
   - 速度制限と画面端処理

4. **Ball.tscn / Ball.gd**
   - KinematicBody2D + CollisionShape2D（RectangleShape2D）
   - 初速ランダム発射
   - move_and_slide または velocity による移動
   - 衝突コールバックで反射処理

5. **LifeCell.tscn / LifeCell.gd**
   - Area2D + CollisionShape2D（RectangleShape2D）
   - 黒い四角（ColorRect または Sprite）
   - ボールが当たったら Playfield に通知 → 破壊 + スコア加算

6. **HUD**
   - CanvasLayer + Label（Score, Lives）
   - ゲームオーバー用ラベル + 「Press SPACE to restart」
   - 改善UI（中央配置など）

7. **Main.tscn**
   - ルート
   - Playfield
   - Paddle / Ball（Playfield が管理する場合が多い）
   - HUD
   - AudioStreamPlayer たち

## 実装ステップ計画（この承認決定に沿って更新）

**Phase 0 — セットアップ（現在進行中）**
- [ ] プロジェクト名変更、ウィンドウサイズ 960x720 設定
- [ ] LICENSE ファイル追加
- [ ] フォルダ・シーン構成作成
- [ ] 効果音用アセット配置準備（簡易音源 or 後で）

**Phase 1 — コアロジック**
- [ ] LifeLogic.gd の完全移植（関数を忠実に）
- [ ] 動作検証用テストコード

**Phase 2 — 物理ノードの基礎作成**
- [ ] LifeCell.tscn + .gd（Area2D）
- [ ] Paddle.tscn + .gd（KinematicBody2D + キー/マウス入力）
- [ ] Ball.tscn + .gd（KinematicBody2D + 発射・反射基本）

**Phase 3 — Playfield とセル管理**
- [ ] Playfield がセルを生成・管理
- [ ] 論理状態と物理ノードの同期
- [ ] セル破壊時のスコア・ノード削除

**Phase 4 — ボール物理・パドル衝突・壁処理**
- [ ] ボールの移動と反射
- [ ] パドルとの衝突時の角度付き反射
- [ ] 下落ち時のライフ減少

**Phase 5 — ライフゲーム進行とステージクリア**
- [ ] 20フレームごとの next_generation
- [ ] 全セル消滅時の再生成
- [ ] ノードの追加/削除と論理状態の同期

**Phase 6 — ゲームフロー + UI改善**
- [ ] ゲームオーバー状態
- [ ] リスタート（SPACE）
- [ ] 改善した HUD（Game Over 表示など）
- [ ] ポーズ機能

**Phase 7 — 音とマウス改善（Q3）**
- [ ] 簡単な効果音再生
- [ ] マウスでパドル移動
- [ ] 全体的な遊びやすさ調整

**Phase 8 — 検証・調整**
- 元のRacket版と並べて挙動比較
- 速度・タイミング調整
- README 更新

## 技術的な注意点（Godot 3.x + 物理方式）

- KinematicBody2D の `move_and_collide` または `move_and_slide` を使用
- セルは Area2D で `body_entered` シグナルを活用（ボール検知）
- セルが多い場合のパフォーマンス：1200上限だが実際は数十〜百程度なので問題小
- ライフ進行は依然として純粋ロジックで行い、結果に応じてノードを spawn/destroy
- ボールの反射は手動で velocity を操作した方が制御しやすい（特にパドル角度）
- Godot 3 の input: `Input.is_action_pressed("ui_left")` など + mouse position
- 効果音は AudioStreamPlayer + preload で簡易に

## 成功基準（変更なし）

- 元のRacket版と同等の遊び心地
- 同じ初期パターン・同じライフ進行
- スコア、ライフ、ゲームオーバー、リスタートが正しく動く
- マウス操作、簡単な音、改善UI が入っている（Q3）

---

**現在のステータス** (2026-07-03):

ユーザーテスト結果:
- パドルはスペース押すまで表示されない（ボールと同時）
- スコア表示されない
- GOなどの文字が白くて見えない（白背景上）
- キー離すとパドルが中央右寄りに勝手に戻る（マウス追従が原因）
- ボールでグライダー壊せるのはOK

前回の修正後さらに:
- _draw 依存を撤廃し、tscnのColorRectに完全依存（即時表示狙い）
- マウス追従を LMB押下中のみに制限（キー離しても戻らない）
- HUDテキストに明示的に黒/赤色をadd_color_overrideで設定
- Backgroundのcolorを明示

これでパドル即表示 + スコア/GO見える + キー離してもその場に留まる になるはず。

ユーザーレポート:
- エラーなし
- グライダー4つ表示 + 下方向移動
- パドル/ボール は少し遅れて表示される
- スペースでボールは飛ぶ
- パドルが左右に動かない（キー操作無効）

根本原因:
- Paddle.gd のマウス追従ロジックが **常に input_x を上書き** していた → キーボード入力が無視される
- マウスカーソルがパドル位置とズレていると、常にマウス追従優先になり矢印キーが効かない
- 表示遅れ: 動的bg + visible=false + update() タイミング

修正適用:
- キーボード入力を優先（input_x != 0 のときはマウスロジックをスキップ）
- シーンに静的白背景を追加（即時表示 + コントラスト向上）
- 表示関連の visible=false を緩和
- tscn の初期位置を最終位置に近づけ（ジャンプ/遅れ低減）

これで矢印キー + マウス両対応（キー優先）でパドルが動くはず。ボール発射も継続。

ユーザーレポート:
- エラーなし
- グライダー4つ表示OK
- パドル/ボールが一瞬だけ出て消える
- グライダーが下にしか移動しない（進化は動いているが操作で壊せない）
- 操作（キー/マウス/スペース）できない
- ボールが出ない

原因（主に）:
- _draw() を使っているのに position 変更後に `update()` を呼んでおらず、再描画が止まる → フラッシュして消える
- ColorRect visible=false にした直後で描画が追いつかない
- inactive 時の follow と launch のタイミングで位置が上書きされやすい
- 入力は動いているが視認できない + ボール即リセット気味

修正:
- Paddle / Ball に update() 呼びを追加（移動後・初期・follow後・launch後）
- launch 時に微小 y デタッチ
- 白背景を Playfield に追加（オリジナル風）
- ポーリングでスペース発射を強化

これでパドル常時表示 + 操作可能 + ボール発射持続 + 見やすいはず。

✅ 承認済み（条件付き）。実装中。

### 完了
- Phase 0: プロジェクト名変更 / LICENSE / README / フォルダ構成 / main_scene設定
- Phase 1: LifeLogic.gd 完全移植
- 主要シーン・スクリプト作成:
  - LifeCell.tscn + .gd（Area2D）
  - Paddle.tscn + .gd（KinematicBody2D + キー/マウス）
  - Ball.tscn + .gd（KinematicBody2D + 発射・反射）
  - HUD.tscn + .gd（改善UI + ポーズ表示）
  - Playfield.gd（セル生成・同期・ライフ進行・ゲームフロー）
  - Main.tscn（配線済み）
- Q3改善:
  - マウス操作対応
  - Pキーでのポーズ
  - 音再生用のAudioStreamPlayer枠組み
  - GameOver / Pause 表示改善

### 現在進行中
- 衝突反射の微調整
- セルとの当たり判定の安定化
- 壁・パドル・セルの反射挙動

**次のアクション**: Godot 3.x で `scenes/Main.tscn` を開いてテスト実行をお願いします。
フィードバックをいただければ即修正します。