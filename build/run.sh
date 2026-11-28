#!/bin/bash
set -uo pipefail

# 生成美化后的单页清单：部署命令 + 各仓库最新 Release 下载地址
# 输出固定写到脚本所在目录的 index.html，可在浏览器中直接访问

OUT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_FILE="${OUT_DIR}/index.html"
TMP_FILE="${OUT_FILE}.tmp"
TIMESTAMP="$(date +"%Y-%m-%d %H:%M:%S")"
VISIBLE_LINKS=8   # 每个仓库默认展示的下载条目数，超出部分折叠

REPOS=(
    "yxing-xyz scripts"
    "trzsz trzsz-go"
    "derailed k9s"
    "jesseduffield lazygit"
    "tsenart vegeta"
    "FiloSottile mkcert"
    "version-fox vfox"
    "jesseduffield lazydocker"
    "v2fly v2ray-core"
    "v2rayA v2rayA"
    "localsend localsend"
    "FelisCatus SwitchyOmega"
    "wagoodman dive"
    "iyear tdl"
)

html_escape() {
    sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

attr_escape() {
    sed -e 's/&/\&amp;/g' -e 's/"/\&quot;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

# 不调用 GitHub API（匿名额度仅 60 次/小时，容易 403），
# 改为跟随 /releases/latest 跳转拿到 tag，再解析发布页的资产列表。
RepoLatestRelease() {
    local owner="$1" repo="$2" effective tag body
    effective="$(curl -sSL -o /dev/null -w '%{url_effective}' \
        "https://github.com/${owner}/${repo}/releases/latest" 2>/dev/null)" || return 0
    case "$effective" in
        */releases/tag/*) ;;
        *) return 0 ;;
    esac
    tag="${effective##*/}"

    body="$(curl -sSL "https://github.com/${owner}/${repo}/releases/expanded_assets/${tag}" 2>/dev/null)" || return 0
    printf '%s\n' "$body" \
        | grep -Eo 'href="[^"]*/releases/download/[^"]+"' \
        | sed -e 's/^href="//' -e 's/"$//' \
        | while IFS= read -r href; do
              case "$href" in
                  http*) printf '%s\n' "$href" ;;
                  *) printf 'https://github.com%s\n' "$href" ;;
              esac
          done \
        | awk '!seen[$0]++'
}

# ---- 部署命令内容 ----
CMD_VOLUME=$(cat <<'EON'
docker volume create home
EON
)

CMD_RUN=$(cat <<'EON'
docker run -dit \
    --name code \
    --hostname code \
    --restart always \
    --privileged \
    --pull always \
    --platform linux/amd64 \
    -p 22:22 \
    -e DOCKER_HOST=tcp://host.docker.internal:2375 \
    -v home:/home \
    registry.cn-hangzhou.aliyuncs.com/yxing-xyz/linux:arch \
    bash -c "mkdir -p /run/sshd && /usr/sbin/sshd -D"
EON
)

CMD_NIX=$(cat <<'EON'
mkdir -p /nix
chown x:x /nix
mkdir -p /etc/nix
su - x -c "curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install | sh -s -- --no-daemon"
tee -a /etc/nix/nix.conf <<'EOF_NIX'
accept-flake-config = true
experimental-features = nix-command flakes
max-jobs = auto
EOF_NIX
chmod 777 -R /opt
EON
)

CMD_USER=$(cat <<'EON'
git clone git@gitee.com:yxing-xyz/scripts.git /opt/scripts
source /home/x/.nix-profile/etc/profile.d/nix.sh
nix registry add nixpkgs /opt/scripts/nix
cd /opt/scripts/nix
nix develop
home-manager switch --flake .#code
EON
)

# ---- 抓取数据 ----
declare -a NAMES=() LINKS=() COUNTS=()
TOTAL_LINKS=0

for entry in "${REPOS[@]}"; do
    owner="${entry%% *}"
    repo="${entry#* }"
    links="$(RepoLatestRelease "$owner" "$repo")"
    count=0
    if [ -n "$links" ]; then
        count="$(printf '%s\n' "$links" | grep -c '^https://' || true)"
    fi
    NAMES+=("${owner}/${repo}")
    LINKS+=("$links")
    COUNTS+=("$count")
    TOTAL_LINKS=$((TOTAL_LINKS + count))
    printf '  · %-28s %s 个下载链接\n' "${owner}/${repo}" "$count" >&2
done

# ---- 渲染 ----
exec 3>"$TMP_FILE"

cat >&3 <<'HTML'
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="dark light">
<title>部署清单与工具下载</title>
<style>
*,*::before,*::after{box-sizing:border-box}
:root{
  color-scheme:dark light;
  --bg:#0d1117;--card:#161c24;--card-2:#1c2430;--text:#eef2f7;--muted:#8b98a9;
  --line:#232c38;--accent:#4f9cf9;--accent-2:#7ee0b8;--code-bg:#0a0e13;
  --shadow:0 1px 0 rgba(255,255,255,.03),0 10px 30px rgba(0,0,0,.35);
}
@media (prefers-color-scheme:light){
  :root{
    --bg:#f5f7fa;--card:#fff;--card-2:#f1f5f9;--text:#1a2029;--muted:#5c6b7f;
    --line:#e2e8f0;--accent:#1f6feb;--accent-2:#0f9d70;
    --shadow:0 1px 3px rgba(16,24,40,.08),0 8px 24px rgba(16,24,40,.06);
  }
}
html{-webkit-text-size-adjust:100%}
body{
  margin:0;min-height:100vh;color:var(--text);font-size:16px;line-height:1.6;
  background:
    radial-gradient(1100px 560px at 12% -12%,rgba(79,156,249,.16),transparent 60%),
    radial-gradient(900px 520px at 100% 0%,rgba(126,224,184,.12),transparent 55%),
    var(--bg);
  font-family:ui-sans-serif,system-ui,-apple-system,"Segoe UI","PingFang SC","Hiragino Sans GB","Microsoft YaHei",sans-serif;
}
a{color:var(--accent);text-decoration:none}
a:hover{text-decoration:underline}
.page{max-width:1080px;margin:0 auto;padding:52px 24px 64px}
.hero{padding:8px 0 34px;border-bottom:1px solid var(--line)}
.eyebrow{margin:0 0 10px;font-size:12px;font-weight:600;letter-spacing:.22em;color:var(--muted)}
.hero h1{
  margin:0;font-size:clamp(28px,5vw,42px);line-height:1.15;letter-spacing:-.02em;
  background:linear-gradient(100deg,var(--text) 0%,var(--accent) 58%,var(--accent-2) 100%);
  -webkit-background-clip:text;background-clip:text;color:transparent;
}
.hero .sub{margin:12px 0 0;font-size:14px;color:var(--muted)}
.hero time{color:var(--text);font-variant-numeric:tabular-nums}
.stats{display:flex;flex-wrap:wrap;gap:10px;list-style:none;margin:24px 0 0;padding:0}
.stats li{display:flex;align-items:baseline;gap:8px;padding:8px 15px;border:1px solid var(--line);border-radius:999px;background:var(--card);box-shadow:var(--shadow)}
.stats strong{font-size:18px;font-variant-numeric:tabular-nums}
.stats span{font-size:12px;color:var(--muted)}
.block{padding-top:46px}
.block-head{display:flex;flex-wrap:wrap;align-items:baseline;justify-content:space-between;gap:8px 16px;margin-bottom:18px}
.block-head h2{margin:0;font-size:22px;letter-spacing:-.01em}
.block-head h2::before{content:"";display:inline-block;width:8px;height:8px;margin-right:10px;border-radius:2px;vertical-align:middle;background:linear-gradient(135deg,var(--accent),var(--accent-2))}
.block-head p{margin:0;font-size:13px;color:var(--muted)}
.cmd-list{display:grid;gap:14px}
.cmd-card{overflow:hidden;border:1px solid var(--line);border-radius:14px;background:var(--card);box-shadow:var(--shadow)}
.cmd-head{display:flex;align-items:flex-start;justify-content:space-between;gap:12px;padding:14px 16px;border-bottom:1px solid var(--line);background:var(--card-2)}
.cmd-head h3{margin:0;font-size:15px}
.cmd-head .note{margin:2px 0 0;font-size:12px;color:var(--muted)}
.copy{flex:none;cursor:pointer;font:inherit;font-size:12px;padding:5px 14px;color:var(--text);background:transparent;border:1px solid var(--line);border-radius:999px;transition:.18s}
.copy:hover{border-color:var(--accent);color:var(--accent)}
.copy.done{border-color:var(--accent-2);color:var(--accent-2)}
pre{margin:0;padding:16px;overflow-x:auto;background:var(--code-bg);color:#e6edf3;font-size:13px;line-height:1.65}
pre code{font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,"Liberation Mono",monospace;white-space:pre}
.tool-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));align-items:start;gap:14px}
.tool{display:flex;flex-direction:column;gap:10px;padding:16px;border:1px solid var(--line);border-radius:14px;background:var(--card);box-shadow:var(--shadow);transition:border-color .18s,transform .18s}
.tool:hover{transform:translateY(-2px);border-color:var(--accent)}
.tool-head{display:flex;align-items:center;justify-content:space-between;gap:10px}
.tool-head h3{margin:0;font-size:15px;font-weight:600;overflow-wrap:anywhere}
.tool-head a{color:var(--text)}
.tool-head a:hover{color:var(--accent);text-decoration:none}
.tool-head .owner{font-weight:400;color:var(--muted)}
.tool-head .out{margin-left:5px;font-size:11px;color:var(--muted)}
.badge{flex:none;min-width:26px;padding:1px 8px;text-align:center;font-size:12px;font-variant-numeric:tabular-nums;color:var(--muted);border:1px solid var(--line);border-radius:999px}
.links{display:grid;gap:2px;margin:0;padding:0;list-style:none}
.links li.extra{display:none}
.links.expanded li.extra{display:block}
.more{align-self:flex-start;cursor:pointer;font:inherit;font-size:12px;padding:4px 10px;color:var(--accent);background:transparent;border:1px solid var(--line);border-radius:999px;transition:.15s}
.more:hover{background:var(--card-2);border-color:var(--accent)}
.links a{display:flex;gap:9px;align-items:flex-start;padding:7px 8px;border-radius:8px;font-size:13px;color:var(--text);transition:background .15s}
.links a:hover{background:var(--card-2);color:var(--accent);text-decoration:none}
.links .dl{flex:none;font-weight:700;color:var(--accent-2)}
.links .fname{overflow-wrap:anywhere}
.empty{margin:0;font-size:13px;color:var(--muted)}
footer{display:flex;flex-wrap:wrap;justify-content:space-between;gap:8px 16px;margin-top:56px;padding-top:20px;border-top:1px solid var(--line);font-size:12px;color:var(--muted)}
@media (max-width:600px){
  .page{padding:34px 16px 48px}
  .stats li{padding:6px 12px}
  .tool-grid{grid-template-columns:1fr}
}
</style>
</head>
<body>
<div class="page">
<header class="hero">
<p class="eyebrow">URL DASHBOARD</p>
<h1>部署清单与工具下载</h1>
<p class="sub">生成时间 <time>__TIMESTAMP__</time></p>
<ul class="stats">
<li><strong>4</strong><span>部署步骤</span></li>
<li><strong>__REPO_COUNT__</strong><span>工具仓库</span></li>
<li><strong>__LINK_COUNT__</strong><span>下载链接</span></li>
</ul>
</header>
<main>
<section class="block" id="deploy">
<div class="block-head"><h2>部署命令</h2><p>按顺序复制执行，前三步在宿主机 / root 下完成</p></div>
<div class="cmd-list">
HTML

print_cmd() {
    local id="$1" title="$2" note="$3" body="$4"
    printf '        <article class="cmd-card">\n' >&3
    printf '          <div class="cmd-head">\n            <div><h3>%s</h3><p class="note">%s</p></div>\n            <button class="copy" type="button" data-target="%s">复制</button>\n          </div>\n' \
        "$title" "$note" "$id" >&3
    printf '          <pre id="%s"><code>%s</code></pre>\n' "$id" "$(printf '%s' "$body" | html_escape)" >&3
    printf '        </article>\n' >&3
}

print_cmd "cmd-volume" "1. 创建 Docker 卷" "在宿主机执行，用于持久化 /home" "$CMD_VOLUME"
print_cmd "cmd-run" "2. 启动开发环境容器" "映射 22 端口，容器内常驻 sshd" "$CMD_RUN"
print_cmd "cmd-nix" "3. root 用户配置 Nix" "以 root 在容器内安装 Nix 并放开 /opt" "$CMD_NIX"
print_cmd "cmd-user" "4. 普通用户初始化" "以 x 用户执行，完成后进入 home-manager 环境" "$CMD_USER"

cat >&3 <<'HTML'
</div>
</section>
<section class="block" id="tools">
<div class="block-head"><h2>工具下载</h2><p>取自各仓库最新的 GitHub Release，点击仓库名可跳转发布页</p></div>
<div class="tool-grid">
HTML

for i in "${!NAMES[@]}"; do
    full="${NAMES[$i]}"
    owner="${full%%/*}"
    repo="${full#*/}"
    links="${LINKS[$i]}"
    count="${COUNTS[$i]}"

    printf '        <article class="tool">\n' >&3
    printf '          <div class="tool-head"><h3><a href="https://github.com/%s/releases/latest" target="_blank" rel="noreferrer noopener"><span class="owner">%s/</span>%s<span class="out">↗</span></a></h3><span class="badge">%s</span></div>\n' \
        "$owner" "$owner" "$repo" "$count" >&3

    if [ -z "$links" ]; then
        printf '          <p class="empty">暂无 Release 资源</p>\n' >&3
    else
        printf '          <ul class="links" id="links-%s">\n' "$i" >&3
        idx=0
        while IFS= read -r url; do
            [ -z "$url" ] && continue
            fname="${url##*/}"
            if [ "$idx" -lt "$VISIBLE_LINKS" ]; then
                cls=""
            else
                cls=' class="extra"'
            fi
            printf '            <li%s><a href="%s" target="_blank" rel="noreferrer noopener"><span class="dl">↓</span><span class="fname">%s</span></a></li>\n' \
                "$cls" \
                "$(printf '%s' "$url" | attr_escape)" \
                "$(printf '%s' "$fname" | html_escape)" >&3
            idx=$((idx + 1))
        done <<< "$links"
        printf '          </ul>\n' >&3
        if [ "$idx" -gt "$VISIBLE_LINKS" ]; then
            printf '          <button class="more" type="button" data-target="links-%s" data-more="展开全部 %s 项" data-less="收起">展开全部 %s 项</button>\n' \
                "$i" "$idx" "$idx" >&3
        fi
    fi

    printf '        </article>\n' >&3
done

cat >&3 <<'HTML'
</div>
</section>
</main>
<footer>
<span>数据来源：GitHub Releases 发布页 · 本页由 url.sh 自动生成</span>
<span>直接解析发布页，不占用 GitHub API 额度</span>
</footer>
</div>
<script>
document.querySelectorAll('.copy').forEach(function (btn) {
    btn.addEventListener('click', function () {
        var pre = document.getElementById(btn.dataset.target);
        if (!pre) return;
        var text = pre.innerText;
        var done = function () {
            btn.textContent = '已复制';
            btn.classList.add('done');
            setTimeout(function () {
                btn.textContent = '复制';
                btn.classList.remove('done');
            }, 1400);
        };
        if (navigator.clipboard && window.isSecureContext) {
            navigator.clipboard.writeText(text).then(done, function () {});
        } else {
            var ta = document.createElement('textarea');
            ta.value = text;
            ta.style.position = 'fixed';
            ta.style.opacity = '0';
            document.body.appendChild(ta);
            ta.select();
            try { document.execCommand('copy'); done(); } catch (e) {}
            document.body.removeChild(ta);
        }
    });
});
document.querySelectorAll('.more').forEach(function (btn) {
    btn.addEventListener('click', function () {
        var list = document.getElementById(btn.dataset.target);
        if (!list) return;
        var expanded = list.classList.toggle('expanded');
        btn.textContent = expanded ? btn.dataset.less : btn.dataset.more;
    });
});
</script>
</body>
</html>
HTML

exec 3>&-

# 关闭写入句柄后再替换占位符，避免 sed -i 换掉 inode 导致后续内容丢失
sed -i \
    -e "s|__TIMESTAMP__|${TIMESTAMP}|" \
    -e "s|__REPO_COUNT__|${#REPOS[@]}|" \
    -e "s|__LINK_COUNT__|${TOTAL_LINKS}|" \
    "$TMP_FILE"
mv "$TMP_FILE" "$OUT_FILE"

printf '已生成：%s\n' "$OUT_FILE"
