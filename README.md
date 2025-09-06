# OpenFST-based NLU 规则

## prompt

基于openfst写一个nlu规则 实现当 query=`播放周杰伦的七里香` 时 intent=`play media` slot=`[周杰伦,七里香]`

基于OpenFST实现的自然语言理解(NLU)规则，用于解析音乐播放意图。

## 功能

当输入查询 `播放周杰伦的七里香` 时，能够解析出：

- Intent: `play_media`
- Slots: `[周杰伦, 七里香]`

支持多种查询模式：

- `播放周杰伦的七里香` (艺术家优先)
- `我想听王菲的传奇` (变体意图)
- `播放江南这首歌` (歌曲优先)

## 文件结构

```bash
fst-nlu/
├── input.syms          # 输入符号表（词汇映射）
├── output.syms         # 输出符号表（标签映射）
├── nlu.txt            # FST规则文本文件（基础OpenFST）
├── nlu.grm            # Thrax语法文件（高级语法）
├── build.sh           # 编译脚本（支持OpenFST和Thrax）
├── test.sh            # 测试脚本（多用例测试）
└── README.md          # 说明文档
```

## 依赖要求

- OpenFST工具包
- Thrax语法编译器（推荐，用于高级语法）

### macOS安装

```bash
brew install openfst thrax
```

### Ubuntu/Windows WSL安装

```bash
sudo apt-get install openfst-tools thrax
```

## 快速开始

### 编译FST规则

```bash
# macos & linux
cd /Users/han/coding/hello-ai/07-specialized-applications/fst-nlu && ./build.sh
# windows
wsl bash -c "cd /mnt/d/coding/hello-ai/07-specialized-applications/fst-nlu && ./build.sh"
```

这将生成以下文件：

- `nlu.fst`: 编译后的FST文件
- `nlu_optimized.fst`: 优化后的FST文件

### 测试规则

```bash
# macos & linux
cd /Users/han/coding/hello-ai/07-specialized-applications/fst-nlu && ./test.sh
# windows
wsl bash -c "cd /mnt/d/coding/hello-ai/07-specialized-applications/fst-nlu && ./test.sh"
```

## FST规则解释

FST规则定义了从输入查询到意图和槽位的状态转换：

1. **状态0**: 初始状态
2. **状态1**: 接收到意图词（"播放"或"我想听"）后的状态，输出intent标签
3. **状态2**: 接收到艺术家名字后的状态，输出artist槽位
4. **状态3**: 接收到"的"后的状态
5. **状态4**: 接收到歌曲名后的状态，输出song槽位
6. **状态5**: 最终状态
7. **状态6**: 歌曲优先模式下的歌曲状态
8. **状态7**: 接收到"这首歌"后的状态

## Thrax语法优势

`nlu.grm` 文件展示了使用Thrax的高级语法：

- **模块化**: 将意图、槽位定义分离
- **可扩展**: 容易添加新规则和变体
- **可读性**: 更接近自然语言描述
- **组合性**: 支持规则的组合和重用

## 扩展规则

要添加新的艺术家或歌曲：

### 使用基础OpenFST (nlu.txt)

1. 在`input.syms`中添加新的词汇映射
2. 在`output.syms`中添加对应的输出标签
3. 在`nlu.txt`中添加相应的状态转换规则
4. 重新编译FST规则

### 使用Thrax (nlu.grm)

1. 在Sigma中添加新词汇
2. 在Labels中添加新标签
3. 在相应Slot定义中添加新映射
4. 重新编译

例如，添加新艺术家"刘德华"：

**基础方式:**

```bash
# 在input.syms中添加
刘德华 25

# 在output.syms中添加
SLOT:artist:刘德华 23

# 在nlu.txt中添加
1 2 刘德华 SLOT:artist:刘德华
```

**Thrax方式:**

```thrax
# 在nlu.grm中修改
Sigma = union ... "刘德华";
Labels = union ... "SLOT:artist:刘德华";
ArtistSlot = ... | "刘德华" -> "SLOT:artist:刘德华";
```

<https://www.openfst.org/twiki/bin/view/GRM/Thrax>
