#!/bin/bash

# OpenFST/Thrax编译脚本-用于将文本格式的FST规则编译为二进制FST文件

# 检查OpenFST是否安装
if ! command -v fstcompile &> /dev/null; then
    echo "错误: OpenFST未安装或不在PATH中"
    echo "请安装OpenFST: brew install openfst (macOS) 或 apt-get install openfst-tools (Ubuntu)"
    exit 1
fi

# 检查是否使用Thrax
USE_THRAX=false
if command -v thraxcompiler &> /dev/null; then
    USE_THRAX=true
    echo "✓ 检测到Thrax，将使用Thrax编译器"
else
    echo "未检测到Thrax，将使用基础OpenFST编译器"
    echo "建议安装Thrax以获得更好的语法支持: apt-get install thrax"
fi

if [ "$USE_THRAX" = true ]; then
    # 检查Thrax所需文件
    required_files=("nlu.grm")
    for file in "${required_files[@]}"; do
        if [ ! -f "$file" ]; then
            echo "错误: 找不到$file文件"
            exit 1
        fi
    done
    
    # 使用Thrax编译
    echo "== 使用Thrax编译FST规则 =="
    
    # 先生成依赖文件
    thraxmakedep nlu.grm
    
    # 使用正确的Thrax编译命令
    thraxcompiler --input_grammar=nlu.grm --output_far=nlu.far
    
    if [ $? -eq 0 ] && [ -f "nlu.far" ]; then
        echo "✓ Thrax编译成功: nlu.far"
        
        # 从FAR文件提取FST
        farextract --filename_prefix=nlu_ nlu.far
        
        if [ -f "nlu_MAIN" ]; then
            cp nlu_MAIN nlu.fst
            echo "✓ FST提取成功: nlu.fst"
        else
            echo "✗ FST提取失败"
            USE_THRAX=false
        fi
    else
        echo "✗ Thrax编译失败，回退到基础OpenFST编译"
        USE_THRAX=false
    fi
fi

if [ "$USE_THRAX" = false ]; then
    # 检查基础OpenFST所需文件
    required_files=("input.syms" "output.syms" "nlu.txt")
    for file in "${required_files[@]}"; do
        if [ ! -f "$file" ]; then
            echo "错误: 找不到$file文件"
            exit 1
        fi
    done
    
    # 使用基础OpenFST编译
    echo "== 使用基础OpenFST编译FST规则 =="
    fstcompile --isymbols=input.syms --osymbols=output.syms nlu.txt nlu.fst
    
    if [ $? -eq 0 ]; then
        echo "✓ FST规则编译成功: nlu.fst"
    else
        echo "✗ FST规则编译失败"
        exit 1
    fi
fi

# 优化FST（适用于两种编译方式）
echo "优化FST..."
fstdeterminize nlu.fst | fstminimize > nlu_optimized.fst

if [ $? -eq 0 ]; then
    echo "✓ FST优化完成: nlu_optimized.fst"
    
    # 显示FST信息
    echo ""
    echo "=== FST信息 ==="
    fstinfo nlu_optimized.fst
    echo ""
    
    # 验证文件大小
    echo "=== 文件信息 ==="
    ls -lh nlu.fst nlu_optimized.fst
    echo ""        
    echo "✓ 编译完成! "
else
    echo "警告: FST优化失败，使用原始版本"
    cp nlu.fst nlu_optimized.fst
fi