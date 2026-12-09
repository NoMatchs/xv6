#!/bin/bash

# 检查参数
if [ "$#" -ne 1 ]; then
    echo "用法: $0 <系统调用名字>"
    echo "例如: $0 trace"
    exit 1
fi

SYSCALL=$1
UPPER_SYSCALL=$(echo "$SYSCALL" | tr '[:lower:]' '[:upper:]')

echo "正在配置系统调用: $SYSCALL ..."

# 1. 检查是否已经存在，防止重复添加
if grep -q "entry(\"$SYSCALL\")" user/usys.pl; then
    echo "⚠️ 用户态接口已经存在，跳过步骤 1 和 2。"
else
    # 修改 user.h
    sed -i "/\/\/ system calls/a int $SYSCALL(int);" user/user.h
    echo "✅ 已在 user/user.h 添加声明"

    # 修改 usys.pl
    sed -i "/entry(\"sbrk\");/a entry(\"$SYSCALL\");" user/usys.pl
    echo "✅ 已在 user/usys.pl 添加 entry"
fi

# 2. 检查 syscall.h 并分配编号
if grep -q "SYS_$SYSCALL" kernel/syscall.h; then
    echo "⚠️ SYS_$SYSCALL 已经存在，跳过编号分配。"
else
    # 获取当前最大的编号并 +1
    MAX_NUM=$(grep "#define SYS_" kernel/syscall.h | awk '{print $3}' | sort -n | tail -1)
    NEW_NUM=$((MAX_NUM + 1))
    echo "#define SYS_$SYSCALL $NEW_NUM" >> kernel/syscall.h
    echo "✅ 已在 kernel/syscall.h 分配编号 SYS_$SYSCALL $NEW_NUM"
fi

# 3. 修改 syscall.c 的声明和数组
if grep -q "sys_$SYSCALL" kernel/syscall.c; then
    echo "⚠️ kernel/syscall.c 已经存在 sys_$SYSCALL，跳过。"
else
    # 在 extern 声明处追加
    sed -i "/extern uint64 sys_close(void);/a extern uint64 sys_$SYSCALL(void);" kernel/syscall.c
    
    # 在 syscalls 数组中追加 (找到最后一项 sys_close 并在其后添加)
    sed -i "/\[SYS_close\]/a \  [SYS_$SYSCALL] sys_$SYSCALL," kernel/syscall.c
    echo "✅ 已在 kernel/syscall.c 添加 extern 声明和数组映射"
fi

# 4. 在 sysproc.c 中生成实现骨架
if grep -q "sys_$SYSCALL(void)" kernel/sysproc.c; then
    echo "⚠️ kernel/sysproc.c 中已存在实现，跳过。"
else
    cat >> kernel/sysproc.c << EOF

// 自动生成的系统调用骨架: $SYSCALL
uint64
sys_$SYSCALL(void)
{
  int n;
  // 从用户态获取第一个参数（假设是整数）
  // argint(0, &n); 
  
  // TODO: 实现你的逻辑
  
  return 0;
}
EOF
    echo "✅ 已在 kernel/sysproc.c 末尾生成函数骨架"
fi

echo "🎉 系统调用 $SYSCALL 配置完成！记得去 sysproc.c 补充具体逻辑。"
