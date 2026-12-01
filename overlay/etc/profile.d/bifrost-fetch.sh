alias neofetch=fastfetch
case $- in
  *i*) [ "$(tty 2>/dev/null)" = /dev/tty1 ] && command -v fastfetch >/dev/null && fastfetch ;;
esac
