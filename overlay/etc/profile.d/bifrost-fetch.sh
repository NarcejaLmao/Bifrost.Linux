alias neofetch=fastfetch
case $- in
  *i*) case "$(tty 2>/dev/null)" in /dev/tty[0-9]*) command -v fastfetch >/dev/null && fastfetch ;; esac ;;
esac
