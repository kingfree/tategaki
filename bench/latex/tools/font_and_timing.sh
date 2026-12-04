#!/bin/bash
# font_and_timing.sh — 复制 HaranoAjiMincho + 计时
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
W="$(cd "$BASE/../.." && pwd)"
SRC=/usr/share/texlive/texmf-dist/fonts/opentype/public/haranoaji/HaranoAjiMincho-Regular.otf
echo "=== font copy ==="
mkdir -p "$BASE/../fonts"
cp -f "$SRC" "$BASE/../fonts/HaranoAjiMincho-Regular.otf"
ls -la "$BASE/../fonts/HaranoAjiMincho-Regular.otf"
md5sum "$SRC" "$BASE/../fonts/HaranoAjiMincho-Regular.otf"
echo "=== timing setup ==="
mkdir -p "$BASE/.scratch/timing"
cd "$BASE/.scratch/timing" || exit 1
# 计时用的 driver：与 src/*.tex 相同的类选项，但语料换成 neko.txt / neko-long.txt
for corpus in neko neko-long; do
  for v in a b c d e f; do
    case "$v" in
      a) cls='\documentclass[tate,book,paper=a5,fontsize=10bp,line_length=440bp,number_of_lines=18,baselineskip=17bp,gutter=56.7636bp,foot_space=80.2756bp]{jlreq}'; extra='\usepackage{luatexja-fontspec}\setmainfont{HaranoAjiMincho-Regular.otf}\pagestyle{empty}\makeatletter\setlength{\evensidemargin}{\oddsidemargin}\makeatother'; eng=lualatex ;;
      b) cls='\documentclass[tate,book,paper=a5,fontsize=10bp,line_length=440bp,number_of_lines=18,baselineskip=17bp,gutter=56.7636bp,foot_space=80.2756bp]{jlreq}'; extra='\pagestyle{empty}\makeatletter\setlength{\evensidemargin}{\oddsidemargin}\makeatother'; eng=uplatex ;;
      c) cls='\documentclass[tate,book,paper=a5,fontsize=10bp,line_length=440bp,number_of_lines=18,baselineskip=17bp,gutter=56.7636bp,foot_space=80.2756bp]{jlreq}'; extra='\pagestyle{empty}\makeatletter\setlength{\evensidemargin}{\oddsidemargin}\makeatother'; eng=platex ;;
      d) cls='\documentclass[a5paper,10pt]{ltjtarticle}'; extra='\usepackage{luatexja-fontspec}\setmainfont[Scale=0.962216]{HaranoAjiMincho-Regular.otf}\setmainjfont{HaranoAjiMincho-Regular.otf}\pagestyle{empty}\makeatletter\renewcommand{\normalsize}{\@setfontsize\normalsize{10.39268bp}{17bp}}\makeatother\normalsize\setlength{\parindent}{10bp}\setlength{\topskip}{5bp}\setlength{\maxdepth}{2.5bp}\setlength{\textwidth}{440bp}\setlength{\textheight}{306bp}\setlength{\headheight}{0pt}\setlength{\headsep}{0pt}\setlength{\footskip}{0pt}\setlength{\oddsidemargin}{\dimexpr 56.7636bp-1in\relax}\setlength{\evensidemargin}{\oddsidemargin}\setlength{\topmargin}{\dimexpr 75bp-1in\relax}'; eng=lualatex ;;
      e) cls='\documentclass[a5paper,10pt]{tarticle}'; extra='\pagestyle{empty}\makeatletter\renewcommand{\normalsize}{\@setfontsize\normalsize{10bp}{17bp}}\InputIfFileExists{jt1mc.fd}{}{}\InputIfFileExists{jy1mc.fd}{}{}\DeclareFontShape{JT1}{mc}{m}{n}{<-> s*[1.039266]tmin10}{}\DeclareFontShape{JY1}{mc}{m}{n}{<-> s*[1.039266]tmin10}{}\makeatother\normalsize\setlength{\parindent}{10bp}\setlength{\textwidth}{440bp}\setlength{\textheight}{306bp}\setlength{\headheight}{0pt}\setlength{\headsep}{0pt}\setlength{\footskip}{0pt}\setlength{\oddsidemargin}{\dimexpr 56.7636bp-1in\relax}\setlength{\evensidemargin}{\oddsidemargin}\setlength{\topmargin}{\dimexpr 75bp-1in\relax}'; eng=platex ;;
      f) cls='\documentclass[a5paper,10pt]{utarticle}'; extra='\pagestyle{empty}\makeatletter\renewcommand{\normalsize}{\@setfontsize\normalsize{10bp}{17bp}}\InputIfFileExists{jt2mc.fd}{}{}\InputIfFileExists{jy2mc.fd}{}{}\DeclareFontShape{JT2}{mc}{m}{n}{<-> s*[1]upjisr-v}{}\DeclareFontShape{JY2}{mc}{m}{n}{<-> s*[1]upjisr-h}{}\makeatother\normalsize\setlength{\parindent}{10bp}\setlength{\textwidth}{440bp}\setlength{\textheight}{306bp}\setlength{\headheight}{0pt}\setlength{\headsep}{0pt}\setlength{\footskip}{0pt}\setlength{\oddsidemargin}{\dimexpr 56.7636bp-1in\relax}\setlength{\evensidemargin}{\oddsidemargin}\setlength{\topmargin}{\dimexpr 75bp-1in\relax}'; eng=uplatex ;;
    esac
    printf '%s\n%s\n' "$cls" "$extra" > "t-$v-$corpus.tex"
    if [ "$v" = e ] || [ "$v" = f ]; then
      printf '\\begin{document}\n\\setlength{\\topskip}{5bp}\\setlength{\\maxdepth}{2.5bp}\n\\input{../../../corpus/%s.txt}\n\\end{document}\n' "$corpus" >> "t-$v-$corpus.tex"
    else
      printf '\\begin{document}\n\\input{../../../corpus/%s.txt}\n\\end{document}\n' "$corpus" >> "t-$v-$corpus.tex"
    fi
  done
done
ls t-*.tex | head -20
echo "=== timing run (3 runs each, /usr/bin/time -v) ==="
: > "$BASE/.scratch/timing/results.txt"
for corpus in neko neko-long; do
  for v in a b c d e f; do
    case "$v" in a|d) eng=lualatex ;; b|f) eng=uplatex ;; c|e) eng=platex ;; esac
    for run in 1 2 3; do
      rm -f "t-$v-$corpus.aux" "t-$v-$corpus.log" "t-$v-$corpus.dvi" "t-$v-$corpus.pdf"
      t1=$( { /usr/bin/time -f "%e" $eng -interaction=nonstopmode -halt-on-error "t-$v-$corpus.tex" > /dev/null 2>/dev/null; } 2>&1 )
      t2=""
      if [ "$eng" != lualatex ]; then
        t2=$( { /usr/bin/time -f "%e" dvipdfmx -p a5 -o "t-$v-$corpus.pdf" "t-$v-$corpus.dvi" > /dev/null 2>/dev/null; } 2>&1 )
      fi
      echo "$corpus $v $eng run$run typeset=$t1 dvipdfmx=$t2" >> "$BASE/.scratch/timing/results.txt"
    done
  done
done
cat "$BASE/.scratch/timing/results.txt"
