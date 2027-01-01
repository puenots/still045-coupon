#!/bin/bash
# STILL 045 パスページを生成する。
# - ディスカウント / イエロー (¥2,500→¥2,000)          : _template_discount.html → ${slug}/
# - スペシャル / オレンジ (¥2,500→¥1,500)                : _template_special.html  → ${slug}-1500/
# - 音楽関係者 / ブルー (¥2,500→¥1,000・UEのみ発行)  : _template_artist.html   → ${slug}-sp/
# - フリー / ピンク (FREE・音楽関係者のみ・UEのみ発行)  : _template_free.html     → ${slug}-free/
# - 2/27(2027)の回 : _template_0227.html(正本)→ 0227/ 。URL は回ごとに分ける(同じ URL だと前回のリンクがまた使えてしまう)
# URLは読めるスラッグ固定（例: /ue/ と /ue-sp/）。独自ドメイン 045.djue.me で公開。
# チケットの地色は受付で渡すリストバンドの色と同じ（イエロー/オレンジ/ブルー/ピンク。当日客=グリーンはバンドのみ）。
# _template_special.html / _template_artist.html / _template_free.html は _template_discount.html から派生生成する（正本は discount 側）。

set -euo pipefail

cd "$(dirname "$0")"

BASE_URL="https://045.djue.me"

# GA4 測定ID。digtracks プロパティ (319283938) に相乗り。
# レポート時は hostname = 045.djue.me で絞る（page_title に DJ 名とクーポン種別が入る）。
GA4_ID="G-4N9ENSKWVH"

# "表示名|スラッグ"
DJS=("UE|ue" "Yuuki|yuuki" "TAKEDA|takeda" "KEIGO|keigo" "鍋奉行|nabe" "09|09" "KOGUSHI|kogushi")
# ディスカウント (¥2,000) だけ作る配布者: STILL 045 の Instagram アカウント配布用
DISC_ONLY_DJS=("STILL 045|still045")
# 音楽関係者パス (¥1,000) を発行する人
ARTIST_DJS=("UE|ue")
# フリーパスを発行する人
FREE_DJS=("UE|ue")

# _template_artist.html を discount 版から派生させる
sed \
 -e 's|DISCOUNT PASS{{TITLE_SUFFIX}}|GUEST PASS{{TITLE_SUFFIX}}|' \
 -e 's|<div class="subtitle">Discount Pass</div>|<div class="subtitle">Guest Pass</div>|' \
 -e 's|--ticket-a: #f7d21e;|--ticket-a: #47b6f0;|' \
 -e 's|--ticket-b: #e6b900;|--ticket-b: #2391d6;|' \
 -e 's|<div class="coupon-value">¥2,000</div>|<div class="coupon-value">¥1,000</div>|' \
 -e 's|aria-label="ディスカウントパス">|aria-label="関係者パス">|' \
 -e 's|<div class="coupon-tag"></div>|<div class="coupon-tag" style="white-space:nowrap;letter-spacing:1px;text-indent:1px">DJ・MC・ダンサー<br>アーティスト・プロモーター専用</div>|' \
 -e 's@STILL 045 | DISCOUNT PASS ¥2,500 → ¥2,000@STILL 045 | GUEST PASS ¥2,500 → ¥1,000@' \
 _template_discount.html > _template_artist.html
echo "wrote  _template_artist.html"

# _template_special.html を discount 版から派生させる
sed \
 -e 's|DISCOUNT PASS{{TITLE_SUFFIX}}|SPECIAL PASS{{TITLE_SUFFIX}}|' \
 -e 's|<div class="subtitle">Discount Pass</div>|<div class="subtitle">Special Pass</div>|' \
 -e 's|--ticket-a: #f7d21e;|--ticket-a: #e07a35;|' \
 -e 's|--ticket-b: #e6b900;|--ticket-b: #c9631f;|' \
 -e 's|<div class="coupon-value">¥2,000</div>|<div class="coupon-value">¥1,500</div>|' \
 -e 's|aria-label="ディスカウントパス">|aria-label="スペシャルパス">|' \
 -e 's@STILL 045 | DISCOUNT PASS ¥2,500 → ¥2,000@STILL 045 | SPECIAL PASS ¥2,500 → ¥1,500@' \
 _template_discount.html > _template_special.html
echo "wrote  _template_special.html"

# _template_free.html を discount 版から派生させる
sed \
 -e 's|DISCOUNT PASS{{TITLE_SUFFIX}}|FREE PASS{{TITLE_SUFFIX}}|' \
 -e 's|<div class="subtitle">Discount Pass</div>|<div class="subtitle">Free Pass</div>|' \
 -e 's|--ticket-a: #f7d21e;|--ticket-a: #ff6ab5;|' \
 -e 's|--ticket-b: #e6b900;|--ticket-b: #ef3f90;|' \
 -e 's|<div class="coupon-value">¥2,000</div>|<div class="coupon-value">FREE</div>|' \
 -e 's|aria-label="ディスカウントパス">|aria-label="フリーパス">|' \
 -e 's|<div class="coupon-tag"></div>|<div class="coupon-tag">フリーゲスト<br><span style="letter-spacing:.5px;font-size:10px;white-space:nowrap">DJ・MC・ダンサー<br>アーティスト・プロモーターのみ</span></div>|' \
 -e 's@STILL 045 | DISCOUNT PASS ¥2,500 → ¥2,000@STILL 045 | FREE PASS（DJ・MC・ダンサー・アーティスト・プロモーターのみ）@' \
 _template_discount.html > _template_free.html
echo "wrote  _template_free.html"

# トップ(index.html)と events/ guide/ djs/ img/ v/ wall/ は公式サイト。ここでは作らない(2027-01-01〜)。
# 元=~/Documents/djue/still045-site/site/build_site.py の dist/ を上書きで入れる。パスの noindex はそのまま。

# (dj, slug) を1行ずつ書く一時ファイル
disc_map=$(mktemp)
special_map=$(mktemp)
artist_map=$(mktemp)
free_map=$(mktemp)
trap 'rm -f "$disc_map" "$special_map" "$artist_map" "$free_map"' EXIT

# 人数注記。空文字なら .coupon-group:empty で非表示になる。
GROUP_NOTE_DISCOUNT=""
GROUP_NOTE_SPECIAL=""
GROUP_NOTE_ARTIST="1枚で3名まで有効"
GROUP_NOTE_FREE="1枚で2名まで有効"

# リストバンド注記（チケット地色と同じ色のバンドを受付で渡す）。空文字なら .coupon-band:empty で非表示。
BAND_NOTE_DISCOUNT=""
BAND_NOTE_SPECIAL=""
BAND_NOTE_ARTIST=""
BAND_NOTE_FREE=""

# カレンダー登録用 .ics(当日 15:00 に通知・説明欄にそのページのパス URL)。回ごとに下の4つを替える
ICS_DAY="20261226"; ICS_STAMP="20261212T000000Z"; ICS_TITLE="STILL 045 Last Saturday of 2026 @ BOOGIE 54"
write_ics() {
  local dir="$1"
  printf '%s\r\n' \
    "BEGIN:VCALENDAR" "VERSION:2.0" "PRODID:-//djue//still045//JA" "METHOD:PUBLISH" \
    "BEGIN:VEVENT" \
    "UID:still045-${ICS_DAY}-${dir}@045.djue.me" \
    "DTSTAMP:${ICS_STAMP}" \
    "DTSTART:${ICS_DAY}T090000Z" "DTEND:${ICS_DAY}T210000Z" \
    "SUMMARY:${ICS_TITLE}" \
    "LOCATION:BOOGIE 54 横浜市中区長者町6-111 B1F" \
    "DESCRIPTION:入口でパスを見せてください\\n${BASE_URL}/${dir}/" \
    "URL:${BASE_URL}/${dir}/" \
    "BEGIN:VALARM" "ACTION:DISPLAY" "DESCRIPTION:STILL 045 今日 18:00〜" "TRIGGER:-PT3H" "END:VALARM" \
    "END:VEVENT" "END:VCALENDAR" > "${dir}/still045.ics"
}

generate() {
  local dj="$1"
  local dir="$2"
  local template="$3"
  local map_file="$4"
  local group_note="$5"
  local band_note="$6"

  printf '%s\t%s\n' "$dj" "$dir" >> "$map_file"

  # 便利ボタン: 全パスに「友達に送る / カレンダー / 地図」。¥1,500 は外に出さないので「友達に送る」なし
  local body_class="has-actions"
  case "$dir" in *-1500) body_class="has-actions no-share" ;; esac

  mkdir -p "$dir"
  write_ics "${dir}"
  sed -e "s|{{DJ_NAME}}|${dj}|g" \
      -e "s|{{TITLE_SUFFIX}}| (${dj})|g" \
      -e "s|{{GA4_ID}}|${GA4_ID}|g" \
      -e "s|{{BASE_URL}}|${BASE_URL}|g" \
      -e "s|{{OG_IMAGE}}|${BASE_URL}/og/${dir}.jpg|g" \
      -e 's|{{LOGO_SRC}}|../logo.png|g' \
      -e "s|{{GROUP_NOTE}}|${group_note}|g" \
      -e "s|{{BAND_NOTE}}|${band_note}|g" \
      -e "s|{{BODY_CLASS}}|${body_class}|g" \
      -e "s|{{PAGE_URL}}|${BASE_URL}/${dir}/|g" \
      "$template" > "${dir}/index.html"
  echo "wrote  ${dir}/index.html"
}

for entry in "${DJS[@]}"; do
  dj="${entry%%|*}"
  slug="${entry##*|}"
  generate "$dj" "$slug" "_template_discount.html" "$disc_map" "$GROUP_NOTE_DISCOUNT" "$BAND_NOTE_DISCOUNT"
  generate "$dj" "${slug}-1500" "_template_special.html" "$special_map" "$GROUP_NOTE_SPECIAL" "$BAND_NOTE_SPECIAL"
done

for entry in "${DISC_ONLY_DJS[@]}"; do
  dj="${entry%%|*}"
  slug="${entry##*|}"
  generate "$dj" "$slug" "_template_discount.html" "$disc_map" "$GROUP_NOTE_DISCOUNT" "$BAND_NOTE_DISCOUNT"
done

for entry in "${ARTIST_DJS[@]}"; do
  dj="${entry%%|*}"
  slug="${entry##*|}"
  generate "$dj" "${slug}-sp" "_template_artist.html" "$artist_map" "$GROUP_NOTE_ARTIST" "$BAND_NOTE_ARTIST"
done

for entry in "${FREE_DJS[@]}"; do
  dj="${entry%%|*}"
  slug="${entry##*|}"
  generate "$dj" "${slug}-free" "_template_free.html" "$free_map" "$GROUP_NOTE_FREE" "$BAND_NOTE_FREE"
done

# ── 2/27(2027)の回 ── /0227/ = 公式サイトに来た人に渡す ¥2,000 パス(イエローのバンド・2027-01-01 keiju)。
# DJ が自分のお客さんに配る分を作るときは /0227/ue/ の形で足す(ロゴの場所 ../ が1段深くなるので generate を直すこと)。
map_0227=$(mktemp)
trap 'rm -f "$disc_map" "$special_map" "$artist_map" "$free_map" "$map_0227"' EXIT
ICS_DAY="20270227"; ICS_STAMP="20270101T000000Z"; ICS_TITLE="STILL 045 @ BOOGIE 54"
generate "STILL 045" "0227" "_template_0227.html" "$map_0227" "$GROUP_NOTE_DISCOUNT" "$BAND_NOTE_DISCOUNT"

{
  echo "# STILL 045 — パスURL一覧"
  echo
  echo "ルートは公式サイト: ${BASE_URL}/"
  echo
  echo "## 2/27 (SAT)・2027"
  echo
  echo "**公式サイトに来た人に渡す分（イエロー・¥2,500 → ¥2,000）:** ${BASE_URL}/0227/"
  echo
  echo "## 12/26 (SAT)・終了"
  echo
  echo "**DJ別 ディスカウント（¥2,500 → ¥2,000）:**"
  echo
  echo "| DJ | URL |"
  echo "|----|-----|"
  while IFS=$'\t' read -r dj dir; do
    echo "| ${dj} | ${BASE_URL}/${dir}/ |"
  done < "$disc_map"
  echo
  echo "**DJ別 スペシャル（¥2,500 → ¥1,500）:**"
  echo
  echo "| DJ | URL |"
  echo "|----|-----|"
  while IFS=$'\t' read -r dj dir; do
    echo "| ${dj} | ${BASE_URL}/${dir}/ |"
  done < "$special_map"
  echo
  echo "**音楽関係者（¥2,500 → ¥1,000・UEのみ発行）:**"
  echo
  echo "| DJ | URL |"
  echo "|----|-----|"
  while IFS=$'\t' read -r dj dir; do
    echo "| ${dj} | ${BASE_URL}/${dir}/ |"
  done < "$artist_map"
  echo
  echo "**フリーパス（FREE・音楽関係者のみ・UEのみ発行）:**"
  echo
  echo "| DJ | URL |"
  echo "|----|-----|"
  while IFS=$'\t' read -r dj dir; do
    echo "| ${dj} | ${BASE_URL}/${dir}/ |"
  done < "$free_map"
  echo
  echo "## ビルド"
  echo
  echo '```bash'
  echo "./build.sh"
  echo '```'
  echo
  echo "独自ドメイン: 045.djue.me（GoDaddy DNS で CNAME 045 → puenots.github.io）。"
  echo "GA4 測定IDは build.sh 冒頭の GA4_ID。"
} > README.md

echo "wrote  README.md"
