# En la Mac el motor a veces se traba con todos los hilos esperandose. `trabado <pid> <registro>` se llama cada 30 s y avisa a los 4 minutos
# de: registro sin crecer, ningun proceso hijo (los compiladores de Metal) y casi nada de procesador usado por el propio motor.
# Mirar el procesador libre de toda la maquina no sirve: el propio macOS lo gasta y una vez tapo el cuelgue durante 89 minutos.
_vq=0; _vt=0; _vc=0
_segundos() { ps -o "${1}time=" -p "$2" 2>/dev/null | awk '{gsub("-", ":"); n = split($1, a, ":"); s = 0; for (i = 1; i <= n; i++) s = s * 60 + a[i]; printf "%d", s}'; }
trabado() {
  local t c; t=$(wc -c < "$2" | tr -d ' '); c=$(_segundos cpu "$1"); [ -n "$c" ] || c=$(_segundos "" "$1"); c=${c:-0}
  if [ "$t" = "$_vt" ] && [ $((c - _vc)) -lt 6 ] && ! pgrep -P "$1" > /dev/null; then _vq=$((_vq + 1)); else _vq=0; fi
  _vt=$t; _vc=$c
  [ $_vq -ge 8 ] && { _vq=0; return 0; }; return 1
}
