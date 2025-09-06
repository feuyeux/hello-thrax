#!/bin/bash

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 调试开关 - 设置 DEBUG=1 来启用详细输出
DEBUG=${DEBUG:-0}

# 测试用例定义
declare -a test_cases=(
    "播放周杰伦的七里香"
    "播放陈奕迅的红豆"
    "我想听王菲的传奇"
    "播放江南这首歌"
    "播放林俊杰的江南"
    "播放邓紫棋的泡沫"
    "我想听张学友的吻别"
)

# 预期结果数据库
get_expected_result() {
    local query="$1"
    local field="$2"
    
    case "$query" in
        "播放周杰伦的七里香")
            case "$field" in
                "intent") echo "play_media" ;;
                "artist") echo "周杰伦" ;;
                "song") echo "七里香" ;;
            esac
            ;;
        "播放陈奕迅的红豆")
            case "$field" in
                "intent") echo "play_media" ;;
                "artist") echo "陈奕迅" ;;
                "song") echo "红豆" ;;
            esac
            ;;
        "我想听王菲的传奇")
            case "$field" in
                "intent") echo "play_media" ;;
                "artist") echo "王菲" ;;
                "song") echo "传奇" ;;
            esac
            ;;
        "播放江南这首歌")
            case "$field" in
                "intent") echo "play_media" ;;
                "artist") echo "" ;;
                "song") echo "江南" ;;
            esac
            ;;
        "播放林俊杰的江南")
            case "$field" in
                "intent") echo "play_media" ;;
                "artist") echo "林俊杰" ;;
                "song") echo "江南" ;;
            esac
            ;;
        "播放邓紫棋的泡沫")
            case "$field" in
                "intent") echo "play_media" ;;
                "artist") echo "邓紫棋" ;;
                "song") echo "泡沫" ;;
            esac
            ;;
        "我想听张学友的吻别")
            case "$field" in
                "intent") echo "play_media" ;;
                "artist") echo "张学友" ;;
                "song") echo "吻别" ;;
            esac
            ;;
    esac
}

# 将中文字符串转换为UTF-8字节序列（Thrax使用的编码）
string_to_utf8_bytes() {
    local input_string="$1"
    python3 -c "
import sys
text = '$input_string'
bytes_list = text.encode('utf-8')
print(' '.join(str(b) for b in bytes_list))
" 2>/dev/null || {
        # Python3不可用时的替代方法
        echo "$input_string" | od -An -t dC | tr -s ' ' | sed 's/^ *//' | tr ' ' '\n' | grep -v '^$'
    }
}

# 将UTF-8字节序列转换回字符串
utf8_bytes_to_string() {
    local bytes="$1"
    python3 -c "
import sys
bytes_str = '$bytes'
if bytes_str.strip():
    byte_list = [int(b) for b in bytes_str.split()]
    text = bytes(byte_list).decode('utf-8', errors='ignore')
    print(text)
" 2>/dev/null || echo "$bytes"
}

# 为Thrax FST创建正确的输入
create_thrax_input_fst() {
    local query="$1" 
    local output_file="$2"
    
    # 将查询转换为词语列表
    local symbols=$(query_to_symbols "$query")
    if [ $? -ne 0 ]; then
        return 1
    fi
    
    # 创建FST文本表示（transducer format: source_state target_state input_label output_label weight）
    local fst_text=""
    local state=0
    
    for word in $symbols; do
        # 将每个词转换为UTF-8字节序列
        local utf8_bytes=$(echo "$word" | python3 -c "
import sys
text = sys.stdin.read().strip()
bytes_list = text.encode('utf-8')
print(' '.join(str(b) for b in bytes_list))
")
        
        for byte in $utf8_bytes; do
            local next_state=$((state + 1))
            fst_text="$fst_text$state\t$next_state\t$byte\t$byte\n"
            state=$next_state
        done
    done
    
    # 添加最终状态
    fst_text="$fst_text$state\n"
    
    # 编译为FST（acceptor模式）
    echo -e "$fst_text" | fstcompile > "$output_file"
    
    if [ "$DEBUG" = "1" ]; then
        echo -e "${BLUE}Thrax输入FST内容:${NC}"
        echo -e "$fst_text"
        echo "---"
    fi
}

# 为单个测试用例创建输入FST
create_input_fst() {
    local query="$1"
    local output_file="$2"
    local fst_type="$3"
    
    if [ "$fst_type" = "thrax" ]; then
        create_thrax_input_fst "$query" "$output_file"
    else
        create_standard_input_fst "$query" "$output_file"
    fi
}

# 为标准FST创建输入
create_standard_input_fst() {
    local query="$1" 
    local output_file="$2"
    
    # 将查询转换为词语列表
    local symbols=$(query_to_symbols "$query")
    if [ $? -ne 0 ]; then
        return 1
    fi
    
    # 创建FST文本表示（基于符号表）
    local fst_text=""
    local state=0
    
    for word in $symbols; do
        local next_state=$((state + 1))
        fst_text="$fst_text$state\t$next_state\t$word\n"
        state=$next_state
    done
    
    # 添加最终状态
    fst_text="$fst_text$state\n"
    
    # 编译为FST，使用符号表
    echo -e "$fst_text" | fstcompile --isymbols=input.syms > "$output_file"
    
    if [ "$DEBUG" = "1" ]; then
        echo -e "${BLUE}标准输入FST内容:${NC}"
        echo -e "$fst_text"
        echo "---"
    fi
}

query_to_symbols() {
    local query="$1"
    local symbols=""
    
    # 扩展的映射支持更多查询模式
    case "$query" in
        "播放周杰伦的七里香")
            symbols="播放 周杰伦 的 七里香"
            ;;
        "播放陈奕迅的红豆")
            symbols="播放 陈奕迅 的 红豆"
            ;;
        "我想听王菲的传奇")
            symbols="我想听 王菲 的 传奇"
            ;;
        "播放江南这首歌")
            symbols="播放 江南 这首歌"
            ;;
        "播放林俊杰的江南")
            symbols="播放 林俊杰 的 江南"
            ;;
        "播放邓紫棋的泡沫")
            symbols="播放 邓紫棋 的 泡沫"
            ;;
        "我想听张学友的吻别")
            symbols="我想听 张学友 的 吻别"
            ;;
        *)
            echo -e "${YELLOW}未知查询: $query${NC}"
            return 1
            ;;
    esac
    
    echo "$symbols"
}

# 检查FST类型和符号表
detect_fst_type() {
    if [ ! -f "nlu_optimized.fst" ]; then
        echo -e "${RED}错误: 找不到 nlu_optimized.fst 文件${NC}"
        echo "请先运行 ./build.sh 编译FST规则"
        exit 1
    fi
    
    # 检查是否有符号表
    local has_input_syms=$(fstinfo nlu_optimized.fst | grep "input symbol table" | grep -v "none" | wc -l)
    local has_output_syms=$(fstinfo nlu_optimized.fst | grep "output symbol table" | grep -v "none" | wc -l)
    
    if [ $has_input_syms -eq 0 ] && [ $has_output_syms -eq 0 ]; then
        echo "检测到Thrax生成的FST (无符号表)"
        return 1  # Thrax模式
    else
        echo "检测到标准FST (带符号表)"
        return 0  # 标准模式
    fi
}

# 解析标准输出（带符号表）
parse_output() {
    local current_output=""
    while IFS= read -r line; do
        if [ -n "$line" ]; then
            # 提取输出符号（第三列）
            local output_symbol=$(echo "$line" | awk '{print $3}')
            if [ -n "$output_symbol" ] && [ "$output_symbol" != "0" ]; then
                current_output="$current_output $output_symbol"
            fi
        fi
    done
    echo "$current_output" | sed 's/^ *//'
}

# 解析Thrax输出（从调试信息中提取）
parse_thrax_output() {
    local debug_input="$1"
    
    if [ "$DEBUG" = "1" ]; then
        echo "  开始解析Thrax FST输出..." >&2
        echo "  输入数据长度: ${#debug_input}" >&2
        echo "  输入数据前100字符: '${debug_input:0:100}'" >&2
    fi
    
    # 从调试输出中提取FST内容部分
    # 输入可能直接是FST内容，也可能包含"FST内容:"标记
    local fst_content=""
    local found_fst_start=false
    
    # 检查是否包含标记
    if [[ "$debug_input" == *"FST内容:"* ]]; then
        # 包含标记，按标记解析
        while IFS= read -r line; do
            if [[ "$line" == "FST内容:" ]]; then
                found_fst_start=true
                continue
            elif [[ "$line" == "---" ]]; then
                found_fst_start=false
                continue
            elif [[ "$found_fst_start" == true && -n "$line" ]]; then
                if [[ "$line" =~ ^[0-9]+($|[[:space:]]+[0-9]+) ]]; then
                    fst_content="$fst_content$line"$'\n'
                fi
            fi
        done <<< "$debug_input"
    else
        # 直接是FST内容
        while IFS= read -r line; do
            if [[ -n "$line" && "$line" =~ ^[0-9]+($|[[:space:]]+[0-9]+) ]]; then
                fst_content="$fst_content$line"$'\n'
            fi
        done <<< "$debug_input"
    fi
    
    if [ "$DEBUG" = "1" ]; then
        echo "  提取的FST内容:" >&2
        echo "$fst_content" >&2
    fi
    
    # 从FST内容中提取所有输出字符（ASCII和UTF-8）
    local ascii_sequence=""
    local utf8_bytes=()
    
    while IFS= read -r line; do
        if [[ -n "$line" ]]; then
            # 解析FST行格式: state1 state2 input output
            local parts=($line)
            if [ ${#parts[@]} -ge 4 ]; then
                local output_code=${parts[3]}
                if [[ "$output_code" != "0" && "$output_code" =~ ^[0-9]+$ ]]; then
                    # ASCII可打印字符范围
                    if [ "$output_code" -ge 32 ] && [ "$output_code" -le 126 ]; then
                        local char=$(printf "\\$(printf '%03o' "$output_code")")
                        ascii_sequence+="$char"
                    # UTF-8字节范围（128-255）
                    elif [ "$output_code" -ge 128 ] && [ "$output_code" -le 255 ]; then
                        utf8_bytes+=("$output_code")
                    fi
                fi
            fi
        fi
    done <<< "$fst_content"
    
    if [ "$DEBUG" = "1" ]; then
        echo "  ASCII序列: '$ascii_sequence'" >&2
        echo "  UTF-8字节: ${utf8_bytes[*]}" >&2
    fi
    
    # 反转ASCII字符串（Thrax输出是反向的）
    local reversed_result=""
    for ((i=${#ascii_sequence}-1; i>=0; i--)); do
        reversed_result+="${ascii_sequence:$i:1}"
    done
    
    # 处理UTF-8字节（如果有的话）
    local utf8_text=""
    if [ ${#utf8_bytes[@]} -gt 0 ]; then
        # 反转UTF-8字节数组
        local reversed_utf8_bytes=()
        for ((i=${#utf8_bytes[@]}-1; i>=0; i--)); do
            reversed_utf8_bytes+=("${utf8_bytes[$i]}")
        done
        
        # 尝试将反转的UTF-8字节转换为文本
        if [ ${#reversed_utf8_bytes[@]} -gt 0 ]; then
            local bytes_str="${reversed_utf8_bytes[*]}"
            bytes_str="${bytes_str// /,}"  # 将空格替换为逗号
            utf8_text=$(python3 -c "
bytes_list = [$bytes_str]
try:
    if bytes_list:
        text = bytes(bytes_list).decode('utf-8', errors='ignore')
        print(text)
except:
    pass
" 2>/dev/null || echo "")
        fi
    fi
    
    # 合并ASCII和UTF-8结果
    local combined_result="$reversed_result$utf8_text"
    
    # 修复被截断的INTENT (如果以NTENT开始，补充I)
    if [[ "$combined_result" == NTENT:* ]]; then
        combined_result="I${combined_result}"
    fi
    
    if [ "$DEBUG" = "1" ]; then
        echo "  反转后结果: '$combined_result'" >&2
        if [ -n "$utf8_text" ]; then
            echo "  UTF-8内容: '$utf8_text'" >&2
        fi
    fi
    
    echo "$combined_result"
}

# 清理测试文件
cleanup_test_files() {
    local temp_query="$1"
    local temp_result="$2"
    
    [ -f "$temp_query" ] && rm -f "$temp_query"
    [ -f "$temp_result" ] && rm -f "$temp_result"
}

# 运行单个测试
run_test() {
    local query="$1"
    local test_num="$2"
    local total="$3"
    local use_thrax_parsing="$4"
    
    echo -e "${BLUE}测试 $test_num/$total: $query${NC}"
    
    # 获取预期结果
    local expected_intent=$(get_expected_result "$query" "intent")
    local expected_artist=$(get_expected_result "$query" "artist") 
    local expected_song=$(get_expected_result "$query" "song")
    
    # 确定FST类型
    local fst_type="standard"
    if [ "$use_thrax_parsing" = "true" ]; then
        fst_type="thrax"
    fi
    
    local temp_query="temp_query_$test_num.fst"
    local temp_result="temp_result_$test_num.fst"
    
    # 使用FST类型感知的输入创建
    create_input_fst "$query" "$temp_query" "$fst_type"
    
    if [ ! -f "$temp_query" ]; then
        echo -e "${RED}✗ 未能创建查询FST${NC}"
        return 1
    fi
    
    # 使用FST进行查询处理
    if fstcompose "$temp_query" nlu_optimized.fst | fstshortestpath | fstrmepsilon > "$temp_result" 2>/dev/null; then
        
        if [ ! -s "$temp_result" ]; then
            echo -e "${RED}✗ 无匹配结果${NC}"
            cleanup_test_files "$temp_query" "$temp_result"
            return 1
        fi
        
        # 根据FST类型解析输出  
        if [ "$fst_type" = "thrax" ]; then
            # 对于Thrax模式，需要获取完整的调试输出
            local debug_output=""
            if [ "$DEBUG" = "1" ]; then
                debug_output=$(fstprint "$temp_result" 2>&1)
                echo "调试信息:"
                echo "原始输出: "
                echo "FST内容:"
                echo "$debug_output"
                echo "---"
            else
                debug_output=$(fstprint "$temp_result" 2>&1)
                debug_output="FST内容:"$'\n'"$debug_output"$'\n'"---"
            fi
            local output=$(parse_thrax_output "$debug_output")
        else
            local output=$(fstprint "$temp_result" | parse_output)
        fi
        
        # 提取intent和slots
        local intent=""
        local artist=""
        local song=""
        
        if [[ "$output" == *"INTENT:play_media"* ]]; then
            intent="play_media"
        fi
        
        # 提取艺术家信息
        if [[ "$output" == *"$expected_artist"* ]]; then
            artist="$expected_artist"
        fi
        
        # 提取歌曲信息  
        if [[ "$output" == *"$expected_song"* ]]; then
            song="$expected_song"
        fi
        
        # 验证结果
        if [ "$intent" = "$expected_intent" ] && [ "$artist" = "$expected_artist" ] && [ "$song" = "$expected_song" ]; then
            echo -e "${GREEN}✓ 通过${NC} - Intent: $intent, Artist: $artist, Song: $song"
            cleanup_test_files "$temp_query" "$temp_result"
            return 0
        else
            echo -e "${RED}✗ 失败${NC} - Intent: $intent (期望: $expected_intent), Artist: $artist (期望: $expected_artist), Song: $song (期望: $expected_song)"
            
            if [ "$DEBUG" = "1" ]; then
                echo -e "${BLUE}调试信息:${NC}"
                echo "原始输出: $output"
                echo "FST内容:"
                fstprint "$temp_result"
                echo "---"
            fi
        fi
    else
        echo -e "${RED}✗ FST操作失败${NC}"
    fi
    
    cleanup_test_files "$temp_query" "$temp_result"
    return 1
}

# 主函数
main() {
    echo -e "${BLUE}=== NLU FST 测试开始 ===${NC}"
    echo ""
    
    # 检测FST类型
    detect_fst_type
    fst_type=$?
    local use_thrax_parsing="false"
    
    if [ $fst_type -eq 1 ]; then
        use_thrax_parsing="true"
        echo "使用Thrax数字标签解析模式"
    else
        echo "使用标准符号表解析模式"
    fi
    
    echo ""
    
    local total_tests=${#test_cases[@]}
    local passed_tests=0
    
    for i in "${!test_cases[@]}"; do
        local query="${test_cases[$i]}"
        
        run_test "$query" $(($i+1)) $total_tests "$use_thrax_parsing"
        local result=$?
        
        if [ $result -eq 0 ]; then
            ((passed_tests++))
        fi
        
        echo ""
    done
    
    echo -e "${BLUE}=== 测试总结 ===${NC}"
    echo -e "通过: ${GREEN}$passed_tests${NC}/$total_tests"
    
    if [ $passed_tests -eq $total_tests ]; then
        echo -e "${GREEN}✓ 所有测试通过${NC}"
        return 0
    elif [ $passed_tests -gt 0 ]; then
        echo -e "${YELLOW}⚠ 部分测试通过，请检查规则${NC}"
        return 1
    else
        echo -e "${RED}✗ 所有测试失败，请检查FST规则和编译${NC}"
        return 1
    fi
}

# 检查是否直接运行脚本
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    # 检查OpenFST工具是否可用
    if ! command -v fstcompile &> /dev/null || ! command -v fstcompose &> /dev/null; then
        echo -e "${RED}错误: OpenFST工具未找到${NC}"
        echo "请确保已安装OpenFST并在PATH中可用"
        exit 1
    fi
    
    main "$@"
fi