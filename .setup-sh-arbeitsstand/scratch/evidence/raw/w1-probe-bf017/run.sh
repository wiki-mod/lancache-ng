source /p/out.sh
print_error "x" 2>/tmp/err; print_skip "y" 2>>/tmp/err
od -c /tmp/err | head -4
