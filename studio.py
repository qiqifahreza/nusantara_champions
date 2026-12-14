#!/usr/bin/env python3
import base64
import copy
import datetime
import json
import os
import re
import shutil
import subprocess
import threading
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MOD_DIR = os.path.join(BASE_DIR, "assets", "mod")
IMG_DIR = os.path.join(MOD_DIR, "images")
FX_DIR = os.path.join(MOD_DIR, "effects")
AUDIO_DIR = os.path.join(MOD_DIR, "audio")
HIST_DIR = os.path.join(MOD_DIR, "history")
CONFIG_PATH = os.path.join(MOD_DIR, "game_config.json")
VERSIONS_META_PATH = os.path.join(HIST_DIR, "versions.json")

for d in (IMG_DIR, FX_DIR, AUDIO_DIR, HIST_DIR):
    os.makedirs(d, exist_ok=True)

FOLDER_MAP = {"images": IMG_DIR, "effects": FX_DIR, "audio": AUDIO_DIR}

FACTORY_DEFAULT_CONFIG = {
    "version": "1.0.0",
    "home": {
        "backgroundType": "procedural_temple",
        "backgroundColor1": "#1A1815",
        "backgroundColor2": "#2F2A24",
        "backgroundImage": "",
        "logoTitle": "NUSANTARA",
        "logoSubtitle": "CHAMPIONS",
        "logoTitleColor": "#1A1816",
        "logoStrokeColor": "#FFFFFF",
        "logoBannerColor": "#E04848",
        "logoTitleSize": 44.0,
        "logoImage": "",
        "logoImageHeight": 130.0,
        "playText": "Play Game",
        "playImage": "",
        "settingsText": "Pengaturan",
        "settingsImage": "",
        "aboutText": "Tentang",
        "aboutImage": "",
        "buttonPrimaryBgColor": "#7B2424",
        "buttonPrimaryBorderColor": "#FF8A80",
        "buttonBgColor": "#000000",
        "buttonBorderColor": "#616161",
        "buttonBorderWidth": 1.5,
        "buttonBorderRadius": 10.0,
        "buttonTextColor": "#FFFFFF",
    },
    "modeSelect": {
        "pageTitle": "PILIH MODE PERTARUNGAN",
        "pageTitleImage": "",
        "singleTitle": "SINGLE PLAYER",
        "singleTitleImage": "",
        "singleDesc": "Pertempuran 1 vs Komputer (Mode Offline).\nCocok untuk latihan dan menguji keahlian elemen.",
        "singleBtnText": "Mulai Latihan",
        "singleDescImage": "",
        "singleBtnImage": "",
        "singleBgColor": "#000000",
        "singleBorderColor": "#FFB74D",
        "singleBorderWidth": 1.8,
        "singleBorderRadius": 14.0,
        "multiTitle": "MULTIPLAYER",
        "multiTitleImage": "",
        "multiDesc": "Pertempuran 1 vs 1 Player (WiFi yang sama).\nCukup masukkan Room Code 4 digit angka.",
        "multiBtnText": "Buat Room / Gabung Room",
        "multiDescImage": "",
        "multiBtnImage": "",
        "multiBgColor": "#000000",
        "multiBorderColor": "#38BDF8",
        "multiBorderWidth": 1.8,
        "multiBorderRadius": 14.0,
    },
    "elementSelect": {
        "backgroundType": "procedural_temple",
        "backgroundColor1": "#1A1815",
        "backgroundColor2": "#2F2A24",
        "backgroundImage": "",
        "headerText": "Pilih Elemen Anda",
        "headerImage": "",
        "selectBtnText": "Pilih",
        "selectBtnImage": "",
        "readyBtnText": "Siap",
        "readyBtnImage": "",
        "gridBorderColor": "#9E9E9E",
        "p1HighlightColor": "#FF4D4D",
        "p2HighlightColor": "#38BDF8",
        "elements": {
            "api": {"nameId": "Api", "nameEn": "Fire", "primaryColor": "#FF4520", "secondaryColor": "#FFAE00", "customLogo": ""},
            "air": {"nameId": "Air", "nameEn": "Water", "primaryColor": "#1E90FF", "secondaryColor": "#00D4FF", "customLogo": ""},
            "es": {"nameId": "Es", "nameEn": "Ice", "primaryColor": "#5CE1E6", "secondaryColor": "#E0FFFF", "customLogo": ""},
            "tanah": {"nameId": "Tanah", "nameEn": "Earth", "primaryColor": "#B87333", "secondaryColor": "#6B4423", "customLogo": ""},
            "tumbuhan": {"nameId": "Tumbuhan", "nameEn": "Nature", "primaryColor": "#32CD32", "secondaryColor": "#98FB98", "customLogo": ""},
            "petir": {"nameId": "Petir", "nameEn": "Lightning", "primaryColor": "#FFD700", "secondaryColor": "#FFF8A6", "customLogo": ""},
            "kegelapan": {"nameId": "Kegelapan", "nameEn": "Darkness", "primaryColor": "#9B51E0", "secondaryColor": "#3C1053", "customLogo": ""},
            "cahaya": {"nameId": "Cahaya", "nameEn": "Light", "primaryColor": "#FFEE93", "secondaryColor": "#FFB703", "customLogo": ""},
            "angin": {"nameId": "Angin", "nameEn": "Wind", "primaryColor": "#7FFFD4", "secondaryColor": "#FFFFFF", "customLogo": ""},
        },
    },
    "stickman": {
        "bodyColor": "#0B0B0D",
        "boneWidth": 5.2,
        "headRadius": 9.0,
        "glowWidth": 8.5,
        "glowBlur": 4.5,
        "scaleMultiplier": 1.0,
        "pedestalTopColor": "#3B3E42",
        "pedestalBottomColor": "#131416",
        "auraParticleCount": 6,
        "auraParticleSize": 3.2,
        "auraParticleSpeed": 3.5,
        "hitBurstCount": 12,
        "rageAuraColor": "#FF3B1F",
    },
    "effects": {
        "effectBlendMode": "screen",
        "effectScale": 1.0,
        "auraEffect": "",
        "attackEffect": "",
        "skill2Effect": "",
        "rageEffect": "",
        "hitEffect": "",
    },
    "audio": {
        "bgmMp3": "",
        "hitMp3": "",
        "dashMp3": "",
        "skillMp3": "",
        "rageMp3": "",
    },
    "hud": {
        "healthBarStyle": "gradient",
        "healthBarHeight": 20.0,
        "healthBarRadius": 6.0,
        "healthBarBorderWidth": 1.5,
        "healthBarBorderColor": "#FFFFFF",
        "healthBarBgColor": "#1A2942",
        "healthColorLow": "#B71C1C",
        "healthColorMid": "#FFB300",
        "healthColorHigh": "#76FF03",
        "profileShape": "circle",
        "profileSize": 34.0,
        "profileBorderWidth": 2.2,
        "profileBgColor": "#000000",
        "showHpNumber": True,
    },
    "defaultMapId": "mountain",
    "maps": [
        {
            "id": "mountain",
            "nameId": "Puncak Mahameru",
            "nameEn": "Mahameru Peaks",
            "type": "procedural_mountain",
            "skyTopColor": "#0A244D",
            "skyBottomColor": "#A9C9DF",
            "groundColor": "#2F3136",
            "groundLineColor": "#9FB4C7",
            "imagePath": "",
        },
        {
            "id": "temple",
            "nameId": "Candi Nusantara",
            "nameEn": "Nusantara Temple",
            "type": "procedural_temple",
            "skyTopColor": "#1A1815",
            "skyBottomColor": "#2F2A24",
            "groundColor": "#1F1B17",
            "groundLineColor": "#D4AF37",
            "imagePath": "",
        },
        {
            "id": "volcano",
            "nameId": "Kawah Ijen Senja",
            "nameEn": "Twilight Crater",
            "type": "procedural_volcano",
            "skyTopColor": "#1C0C2B",
            "skyBottomColor": "#FFB74D",
            "groundColor": "#1A1216",
            "groundLineColor": "#FF7043",
            "imagePath": "",
        },
    ],
}


def load_config():
    if not os.path.exists(CONFIG_PATH):
        save_config(copy.deepcopy(FACTORY_DEFAULT_CONFIG))
    with open(CONFIG_PATH, "r", encoding="utf-8") as f:
        cfg = json.load(f)
    for k in ("effects", "audio"):
        if k not in cfg:
            cfg[k] = copy.deepcopy(FACTORY_DEFAULT_CONFIG[k])
    return cfg


def save_config(cfg):
    with open(CONFIG_PATH, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2, ensure_ascii=False)


def load_versions_meta():
    if not os.path.exists(VERSIONS_META_PATH):
        return []
    with open(VERSIONS_META_PATH, "r", encoding="utf-8") as f:
        return json.load(f)


def save_versions_meta(meta):
    with open(VERSIONS_META_PATH, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2, ensure_ascii=False)


def create_snapshot(label, notes=""):
    cfg = load_config()
    meta = load_versions_meta()
    ts = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
    vid = f"v_{ts}_{len(meta) + 1}"
    snap_file = f"{vid}.json"
    cfg_copy = copy.deepcopy(cfg)
    cfg_copy["version"] = label
    with open(os.path.join(HIST_DIR, snap_file), "w", encoding="utf-8") as f:
        json.dump(cfg_copy, f, indent=2, ensure_ascii=False)
    entry = {
        "id": vid,
        "label": label,
        "notes": notes,
        "file": snap_file,
        "createdAt": datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
    }
    meta.insert(0, entry)
    save_versions_meta(meta)
    return entry


if not load_versions_meta():
    create_snapshot("v1.0.0-baseline", "Initial default Nusantara Champions configuration")


HTML_PAGE = r"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<title>Nusantara Champions — Advanced Mod Studio</title>
<style>
  :root { --bg:#111114; --panel:#1b1c22; --panel2:#24262f; --border:#343746; --accent:#f59e0b; --danger:#ef4444; --ok:#22c55e; --text:#f3f4f6; --muted:#9ca3af; }
  * { box-sizing:border-box; font-family:'Segoe UI',system-ui,sans-serif; }
  body { margin:0; background:var(--bg); color:var(--text); display:flex; flex-direction:column; height:100vh; }
  header { background:#16171d; border-bottom:1px solid var(--border); padding:10px 18px; display:flex; align-items:center; justify-content:space-between; gap:10px; }
  header h1 { margin:0; font-size:17px; letter-spacing:1px; color:var(--accent); }
  .toolbar { display:flex; gap:8px; flex-wrap:wrap; align-items:center; }
  button { background:var(--panel2); color:var(--text); border:1px solid var(--border); padding:7px 12px; border-radius:7px; cursor:pointer; font-weight:600; font-size:12px; }
  button:hover { border-color:var(--accent); }
  button.blue { background:#0284c7; border-color:#38bdf8; color:#fff; }
  button.danger { background:#991b1b; border-color:#ef4444; color:#fff; }
  button.ok { background:#15803d; border-color:#22c55e; color:#fff; }
  .main { display:flex; flex:1; overflow:hidden; }
  nav { width:220px; background:#15161b; border-right:1px solid var(--border); padding:10px; display:flex; flex-direction:column; gap:5px; overflow-y:auto; }
  nav button { text-align:left; padding:9px 11px; border-radius:8px; background:transparent; border:1px solid transparent; }
  nav button.active { background:var(--panel2); border-color:var(--accent); color:var(--accent); }
  .workspace { flex:1; display:grid; grid-template-columns:1.18fr 0.82fr; overflow:hidden; }
  .editor-pane { padding:16px 20px; overflow-y:auto; border-right:1px solid var(--border); }
  .preview-pane { padding:16px; overflow-y:auto; background:#0d0e12; display:flex; flex-direction:column; gap:12px; }
  .card { background:var(--panel); border:1px solid var(--border); border-radius:10px; padding:14px; margin-bottom:14px; }
  .card h3 { margin:0 0 10px 0; font-size:14px; color:var(--accent); display:flex; justify-content:space-between; align-items:center; }
  .grid2 { display:grid; grid-template-columns:1fr 1fr; gap:10px; }
  .grid3 { display:grid; grid-template-columns:1fr 1fr 1fr; gap:10px; }
  label { display:flex; flex-direction:column; gap:4px; font-size:12px; color:var(--muted); }
  input[type="text"], input[type="number"], select, textarea { background:#101116; color:var(--text); border:1px solid var(--border); border-radius:6px; padding:6px 8px; font-size:12.5px; width:100%; }
  input[type="color"] { width:100%; height:32px; border:1px solid var(--border); border-radius:6px; background:#101116; cursor:pointer; }
  input[type="range"] { width:100%; }
  .preview-box { background:#161820; border:1px solid var(--border); border-radius:10px; padding:10px; }
  canvas { width:100%; border-radius:8px; background:#000; display:block; }
  .list-item { display:flex; align-items:center; justify-content:space-between; gap:8px; background:var(--panel2); border:1px solid var(--border); padding:9px 10px; border-radius:8px; margin-bottom:8px; }
  .badge { font-size:11px; padding:2px 7px; border-radius:5px; background:#334155; color:#e2e8f0; }
  .toast { position:fixed; bottom:16px; right:16px; background:#15803d; color:#fff; padding:10px 16px; border-radius:8px; font-weight:700; display:none; z-index:99; }
</style>
</head>
<body>
<header>
  <h1>⚔️ NUSANTARA CHAMPIONS — MOD STUDIO</h1>
  <div class="toolbar">
    <span class="badge" id="verBadge">v1.0.0</span>
    <button class="ok" onclick="saveConfig(false)">💾 Save Update</button>
    <button class="blue" onclick="promptSnapshot()">📸 Snapshot</button>
    <button onclick="exportJson()">⬇️ Export</button>
    <button onclick="document.getElementById('importFile').click()">⬆️ Import</button>
    <input type="file" id="importFile" accept=".json" style="display:none" onchange="importJson(event)" />
    <button class="danger" onclick="resetSection('ALL')">♻️ Reset All</button>
  </div>
</header>

<div class="main">
  <nav>
    <button class="active" onclick="switchTab('home', this)">🏠 Beranda</button>
    <button onclick="switchTab('mode', this)">🎮 Mode Single / Multi</button>
    <button onclick="switchTab('elements', this)">🔥 Elemen & Logo</button>
    <button onclick="switchTab('stickman', this)">🥷 Stickman & Partikel</button>
    <button onclick="switchTab('effects', this)">✨ Efek (JPG/GIF/MP4)</button>
    <button onclick="switchTab('audio', this)">🎵 Musik & SFX (MP3)</button>
    <button onclick="switchTab('maps', this)">🗺️ Map & Latar Game</button>
    <button onclick="switchTab('hud', this)">❤️ Bar Darah & Profil</button>
    <button onclick="switchTab('versions', this)">⏪ Version & Downgrade</button>
    <button onclick="switchTab('media', this)">🖼️ Galeri Media</button>
  </nav>

  <div class="workspace">
    <div class="editor-pane" id="editorPane"></div>
    <div class="preview-pane">
      <div class="preview-box">
        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom:6px;">
          <strong style="font-size:13px; color:#f59e0b;">LIVE VISUAL PREVIEW</strong>
          <select id="previewModeSelect" style="width:auto;" onchange="renderPreview()">
            <option value="home">Preview: Beranda</option>
            <option value="battle">Preview: Map + Stickman + HUD</option>
            <option value="stickman">Preview: Stickman + Aura</option>
          </select>
        </div>
        <canvas id="previewCanvas" width="640" height="360"></canvas>
      </div>
      <div class="card" style="margin-bottom:0;">
        <h3>Info Modding Nusantara Champions</h3>
        <div id="ffmpegStatus" style="font-size:12px; color:#cbd5e1; line-height:1.5;"></div>
      </div>
    </div>
  </div>
</div>

<div class="toast" id="toast"></div>

<script>
let cfg = null, versions = [], media = {images:[], effects:[], audio:[]}, hasFfmpeg = false;
let currentTab = 'home', animTick = 0;

function toast(msg, isErr=false) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.style.background = isErr ? '#b91c1c' : '#15803d';
  el.style.display = 'block';
  setTimeout(() => el.style.display = 'none', 2800);
}

async function fetchAll() {
  const res = await fetch('/api/config');
  const data = await res.json();
  cfg = data.config;
  versions = data.versions || [];
  media = data.media || {images:[], effects:[], audio:[]};
  hasFfmpeg = !!data.hasFfmpeg;
  document.getElementById('verBadge').textContent = cfg.version || '1.0.0';
  document.getElementById('ffmpegStatus').innerHTML =
    `• Efek <b>JPG / GIF / MP4</b> otomatis disimpan ke <code>assets/mod/effects/</code>.<br>` +
    `• Status <code>ffmpeg</code> (konversi MP4 → Looping GIF in-game): <b style="color:${hasFfmpeg?'#22c55e':'#f59e0b'}">${hasFfmpeg ? 'TERSEDIA ✅' : 'TIDAK ADA (Gunakan GIF/JPG langsung atau install ffmpeg)'}</b>.<br>` +
    `• Musik & SFX <b>MP3</b> disimpan ke <code>assets/mod/audio/</code>.<br>` +
    `• Setelah klik <b>Save Update</b>, tekan ikon <b>↻</b> di Beranda game atau jalankan ulang <code>flutter run</code>.`;
  renderEditor();
  renderPreview();
}

function switchTab(tab, btn) {
  currentTab = tab;
  document.querySelectorAll('nav button').forEach(b => b.classList.remove('active'));
  btn.classList.add('active');
  if (tab === 'home') document.getElementById('previewModeSelect').value = 'home';
  else if (tab === 'stickman' || tab === 'elements' || tab === 'effects') document.getElementById('previewModeSelect').value = 'stickman';
  else if (tab === 'maps' || tab === 'hud') document.getElementById('previewModeSelect').value = 'battle';
  renderEditor();
  renderPreview();
}

async function saveConfig(silent=false) {
  const res = await fetch('/api/config', {
    method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(cfg)
  });
  if (res.ok && !silent) toast('✅ Tersimpan ke assets/mod/game_config.json!');
}

function uploadMedia(folder, accept, onDone) {
  const inp = document.createElement('input');
  inp.type = 'file';
  inp.accept = accept;
  inp.onchange = () => {
    const file = inp.files[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = async () => {
      const b64 = reader.result.split(',')[1];
      toast('⏳ Mengunggah ' + file.name + '...');
      const res = await fetch('/api/upload_media', {
        method: 'POST',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify({ folder, filename: file.name, dataBase64: b64 })
      });
      const data = await res.json();
      if (data.path) {
        onDone(data.path);
        await saveConfig(true);
        await fetchAll();
        toast(data.note || ('✅ Terunggah: ' + data.path));
      } else {
        toast('❌ Upload gagal: ' + (data.error || ''), true);
      }
    };
    reader.readAsDataURL(file);
  };
  inp.click();
}

function setNested(path, val) {
  const parts = path.split('.');
  let obj = cfg;
  for (let i = 0; i < parts.length - 1; i++) obj = obj[parts[i]];
  obj[parts[parts.length - 1]] = val;
  renderPreview();
}

function mediaPickerRow(label, folder, accept, pathKey, currentVal) {
  const list = media[folder] || [];
  const opts = [`<option value="">-- Default / Kosong --</option>`]
    .concat(list.map(p => `<option value="${p}" ${currentVal === p ? 'selected' : ''}>${p}</option>`)).join('');
  return `
    <div style="grid-column:span 2;">
      <label>${label}</label>
      <div style="display:flex; gap:6px; margin-top:4px;">
        <select onchange="setNested('${pathKey}', this.value); renderEditor();">${opts}</select>
        <button type="button" class="blue" onclick="uploadMedia('${folder}', '${accept}', p => setNested('${pathKey}', p))">Upload</button>
        <button type="button" class="danger" onclick="setNested('${pathKey}', ''); renderEditor();">Remove</button>
      </div>
    </div>`;
}

function renderEditor() {
  if (!cfg) return;
  const pane = document.getElementById('editorPane');

  if (currentTab === 'home') {
    const h = cfg.home;
    pane.innerHTML = `
      <div class="card">
        <h3>Latar Belakang Beranda <button class="danger" onclick="resetSection('home')">Reset</button></h3>
        <div class="grid2">
          <label>Tipe Latar
            <select onchange="setNested('home.backgroundType', this.value); renderEditor();">
              <option value="procedural_temple" ${h.backgroundType==='procedural_temple'?'selected':''}>Candi + Obor</option>
              <option value="gradient" ${h.backgroundType==='gradient'?'selected':''}>Gradien Warna</option>
              <option value="image" ${h.backgroundType==='image'?'selected':''}>Gambar / GIF / MP4</option>
            </select>
          </label>
          <div></div>
          <label>Warna 1 <input type="color" value="${h.backgroundColor1}" oninput="setNested('home.backgroundColor1', this.value)" /></label>
          <label>Warna 2 <input type="color" value="${h.backgroundColor2}" oninput="setNested('home.backgroundColor2', this.value)" /></label>
          ${mediaPickerRow('Background Beranda (JPG/PNG/GIF/MP4)', 'images', 'image/*,video/mp4', 'home.backgroundImage', h.backgroundImage)}
        </div>
      </div>
      <div class="card">
        <h3>Logo Beranda</h3>
        <div class="grid2">
          <label>Judul Utama <input type="text" value="${h.logoTitle}" oninput="setNested('home.logoTitle', this.value)" /></label>
          <label>Subjudul <input type="text" value="${h.logoSubtitle}" oninput="setNested('home.logoSubtitle', this.value)" /></label>
          <label>Warna Teks <input type="color" value="${h.logoTitleColor}" oninput="setNested('home.logoTitleColor', this.value)" /></label>
          <label>Warna Stroke <input type="color" value="${h.logoStrokeColor}" oninput="setNested('home.logoStrokeColor', this.value)" /></label>
          <label>Warna Banner <input type="color" value="${h.logoBannerColor}" oninput="setNested('home.logoBannerColor', this.value)" /></label>
          <label>Ukuran Logo (${h.logoTitleSize}) <input type="range" min="24" max="64" step="1" value="${h.logoTitleSize}" oninput="setNested('home.logoTitleSize', parseFloat(this.value)); renderEditor();" /></label>
          ${mediaPickerRow('Logo Gambar PNG/GIF/MP4 (Opsional)', 'images', 'image/*,video/mp4', 'home.logoImage', h.logoImage)}
          <label style="grid-column:span 2;">Tinggi Logo Gambar (${h.logoImageHeight||130}px)
            <input type="range" min="60" max="240" step="5" value="${h.logoImageHeight||130}" oninput="setNested('home.logoImageHeight', parseFloat(this.value)); renderEditor();" />
          </label>
        </div>
      </div>
      <div class="card">
        <h3>Border & Teks Tombol Beranda</h3>
        <div class="grid3">
          <label>Play <input type="text" value="${h.playText}" oninput="setNested('home.playText', this.value)" /></label>
          <label>Settings <input type="text" value="${h.settingsText}" oninput="setNested('home.settingsText', this.value)" /></label>
          <label>About <input type="text" value="${h.aboutText}" oninput="setNested('home.aboutText', this.value)" /></label>
          <label>BG Utama <input type="color" value="${h.buttonPrimaryBgColor}" oninput="setNested('home.buttonPrimaryBgColor', this.value)" /></label>
          <label>Border Utama <input type="color" value="${h.buttonPrimaryBorderColor}" oninput="setNested('home.buttonPrimaryBorderColor', this.value)" /></label>
          <label>Warna Teks <input type="color" value="${h.buttonTextColor}" oninput="setNested('home.buttonTextColor', this.value)" /></label>
          <label>BG Lain <input type="color" value="${h.buttonBgColor}" oninput="setNested('home.buttonBgColor', this.value)" /></label>
          <label>Border Lain <input type="color" value="${h.buttonBorderColor}" oninput="setNested('home.buttonBorderColor', this.value)" /></label>
          <label>Radius & Tebal <div style="display:flex; gap:6px;"><input type="number" step="0.5" value="${h.buttonBorderRadius}" oninput="setNested('home.buttonBorderRadius', parseFloat(this.value)||0)" /><input type="number" step="0.5" value="${h.buttonBorderWidth}" oninput="setNested('home.buttonBorderWidth', parseFloat(this.value)||1)" /></div></label>
        </div>
        <div class="grid2" style="margin-top:10px;">
          ${mediaPickerRow('Ganti Teks Play Dengan Gambar/GIF', 'images', 'image/*,video/mp4', 'home.playImage', h.playImage||'')}
          ${mediaPickerRow('Ganti Teks Pengaturan Dengan Gambar/GIF', 'images', 'image/*,video/mp4', 'home.settingsImage', h.settingsImage||'')}
          ${mediaPickerRow('Ganti Teks Tentang Dengan Gambar/GIF', 'images', 'image/*,video/mp4', 'home.aboutImage', h.aboutImage||'')}
        </div>
      </div>`;
  }

  else if (currentTab === 'mode') {
    const m = cfg.modeSelect;
    pane.innerHTML = `
      <div class="card">
        <h3>Mode Single Player & Multiplayer <button class="danger" onclick="resetSection('modeSelect')">Reset</button></h3>
        <label style="margin-bottom:10px;">Judul Halaman <input type="text" value="${m.pageTitle}" oninput="setNested('modeSelect.pageTitle', this.value)" /></label>
        <div class="grid2" style="margin-bottom:10px;">
          ${mediaPickerRow('Ganti Judul Halaman Dengan Gambar/GIF', 'images', 'image/*,video/mp4', 'modeSelect.pageTitleImage', m.pageTitleImage||'')}
        </div>
        <div class="grid2">
          <div class="card" style="margin:0; border-color:${m.singleBorderColor}">
            <h3 style="color:${m.singleBorderColor}">Single Player</h3>
            <label>Judul <input type="text" value="${m.singleTitle}" oninput="setNested('modeSelect.singleTitle', this.value)" /></label>
            <label style="margin-top:6px;">Deskripsi <textarea rows="3" oninput="setNested('modeSelect.singleDesc', this.value)">${m.singleDesc}</textarea></label>
            <label style="margin-top:6px;">Teks Tombol <input type="text" value="${m.singleBtnText}" oninput="setNested('modeSelect.singleBtnText', this.value)" /></label>
            <div class="grid2" style="margin-top:6px;">
              ${mediaPickerRow('GIF/Gambar Judul Single', 'images', 'image/*,video/mp4', 'modeSelect.singleTitleImage', m.singleTitleImage||'')}
              ${mediaPickerRow('GIF/Gambar Isi Deskripsi', 'images', 'image/*,video/mp4', 'modeSelect.singleDescImage', m.singleDescImage||'')}
              ${mediaPickerRow('GIF/Gambar Tombol Single', 'images', 'image/*,video/mp4', 'modeSelect.singleBtnImage', m.singleBtnImage||'')}
            </div>
            <div class="grid2" style="margin-top:6px;">
              <label>Border <input type="color" value="${m.singleBorderColor}" oninput="setNested('modeSelect.singleBorderColor', this.value)" /></label>
              <label>BG <input type="color" value="${m.singleBgColor}" oninput="setNested('modeSelect.singleBgColor', this.value)" /></label>
              <label>Tebal <input type="number" step="0.2" value="${m.singleBorderWidth}" oninput="setNested('modeSelect.singleBorderWidth', parseFloat(this.value)||1)" /></label>
              <label>Radius <input type="number" step="1" value="${m.singleBorderRadius}" oninput="setNested('modeSelect.singleBorderRadius', parseFloat(this.value)||8)" /></label>
            </div>
          </div>
          <div class="card" style="margin:0; border-color:${m.multiBorderColor}">
            <h3 style="color:${m.multiBorderColor}">Multiplayer</h3>
            <label>Judul <input type="text" value="${m.multiTitle}" oninput="setNested('modeSelect.multiTitle', this.value)" /></label>
            <label style="margin-top:6px;">Deskripsi <textarea rows="3" oninput="setNested('modeSelect.multiDesc', this.value)">${m.multiDesc}</textarea></label>
            <label style="margin-top:6px;">Teks Tombol <input type="text" value="${m.multiBtnText}" oninput="setNested('modeSelect.multiBtnText', this.value)" /></label>
            <div class="grid2" style="margin-top:6px;">
              ${mediaPickerRow('GIF/Gambar Judul Multi', 'images', 'image/*,video/mp4', 'modeSelect.multiTitleImage', m.multiTitleImage||'')}
              ${mediaPickerRow('GIF/Gambar Isi Deskripsi', 'images', 'image/*,video/mp4', 'modeSelect.multiDescImage', m.multiDescImage||'')}
              ${mediaPickerRow('GIF/Gambar Tombol Multi', 'images', 'image/*,video/mp4', 'modeSelect.multiBtnImage', m.multiBtnImage||'')}
            </div>
            <div class="grid2" style="margin-top:6px;">
              <label>Border <input type="color" value="${m.multiBorderColor}" oninput="setNested('modeSelect.multiBorderColor', this.value)" /></label>
              <label>BG <input type="color" value="${m.multiBgColor}" oninput="setNested('modeSelect.multiBgColor', this.value)" /></label>
              <label>Tebal <input type="number" step="0.2" value="${m.multiBorderWidth}" oninput="setNested('modeSelect.multiBorderWidth', parseFloat(this.value)||1)" /></label>
              <label>Radius <input type="number" step="1" value="${m.multiBorderRadius}" oninput="setNested('modeSelect.multiBorderRadius', parseFloat(this.value)||8)" /></label>
            </div>
          </div>
        </div>
      </div>`;
  }

  else if (currentTab === 'elements') {
    const es = cfg.elementSelect;
    pane.innerHTML = `
      <div class="card">
        <h3>Latar & Teks Pemilihan Elemen <button class="danger" onclick="resetSection('elementSelect')">Reset</button></h3>
        <div class="grid3">
          <label>Tipe Latar
            <select onchange="setNested('elementSelect.backgroundType', this.value); renderEditor();">
              <option value="procedural_temple" ${es.backgroundType==='procedural_temple'?'selected':''}>Candi + Obor</option>
              <option value="gradient" ${es.backgroundType==='gradient'?'selected':''}>Gradien</option>
              <option value="image" ${es.backgroundType==='image'?'selected':''}>Gambar / GIF / MP4</option>
            </select>
          </label>
          <label>Warna 1 <input type="color" value="${es.backgroundColor1}" oninput="setNested('elementSelect.backgroundColor1', this.value)" /></label>
          <label>Warna 2 <input type="color" value="${es.backgroundColor2}" oninput="setNested('elementSelect.backgroundColor2', this.value)" /></label>
          <label>Judul Atas <input type="text" value="${es.headerText}" oninput="setNested('elementSelect.headerText', this.value)" /></label>
          <label>Teks Pilih <input type="text" value="${es.selectBtnText}" oninput="setNested('elementSelect.selectBtnText', this.value)" /></label>
          <label>Teks Siap <input type="text" value="${es.readyBtnText}" oninput="setNested('elementSelect.readyBtnText', this.value)" /></label>
          <label>Border Grid <input type="color" value="${es.gridBorderColor}" oninput="setNested('elementSelect.gridBorderColor', this.value)" /></label>
          <label>Highlight P1 <input type="color" value="${es.p1HighlightColor}" oninput="setNested('elementSelect.p1HighlightColor', this.value)" /></label>
          <label>Highlight P2 <input type="color" value="${es.p2HighlightColor}" oninput="setNested('elementSelect.p2HighlightColor', this.value)" /></label>
          ${mediaPickerRow('Background Pemilihan Elemen', 'images', 'image/*,video/mp4', 'elementSelect.backgroundImage', es.backgroundImage)}
          ${mediaPickerRow('GIF/Gambar Judul Atas (Pilih Elemen)', 'images', 'image/*,video/mp4', 'elementSelect.headerImage', es.headerImage||'')}
          ${mediaPickerRow('GIF/Gambar Tombol Pilih', 'images', 'image/*,video/mp4', 'elementSelect.selectBtnImage', es.selectBtnImage||'')}
          ${mediaPickerRow('GIF/Gambar Tombol Siap', 'images', 'image/*,video/mp4', 'elementSelect.readyBtnImage', es.readyBtnImage||'')}
        </div>
      </div>
      <div class="card">
        <h3>9 Elemen & Logo Kustom</h3>
        ${Object.keys(es.elements).map(k => {
          const el = es.elements[k];
          return `
            <div class="list-item" style="flex-direction:column; align-items:stretch;">
              <div style="display:flex; justify-content:space-between;">
                <strong style="color:${el.primaryColor}">${k.toUpperCase()}</strong>
                <span class="badge">${el.customLogo ? 'Logo Kustom' : 'Ikon Bawaan'}</span>
              </div>
              <div style="display:grid; grid-template-columns:1fr 1fr 70px 70px; gap:8px; margin-top:6px;">
                <label>Nama ID <input type="text" value="${el.nameId}" oninput="setNested('elementSelect.elements.${k}.nameId', this.value)" /></label>
                <label>Name EN <input type="text" value="${el.nameEn}" oninput="setNested('elementSelect.elements.${k}.nameEn', this.value)" /></label>
                <label>Utama <input type="color" value="${el.primaryColor}" oninput="setNested('elementSelect.elements.${k}.primaryColor', this.value)" /></label>
                <label>Sekunder <input type="color" value="${el.secondaryColor}" oninput="setNested('elementSelect.elements.${k}.secondaryColor', this.value)" /></label>
              </div>
              <div style="display:flex; gap:6px; margin-top:6px;">
                <input type="text" readonly value="${el.customLogo}" placeholder="Logo PNG/GIF..." />
                <button class="blue" onclick="uploadMedia('images', 'image/*', p => setNested('elementSelect.elements.${k}.customLogo', p))">Upload</button>
                <button class="danger" onclick="setNested('elementSelect.elements.${k}.customLogo', ''); renderEditor();">Remove</button>
              </div>
            </div>`;
        }).join('')}
      </div>`;
  }

  else if (currentTab === 'stickman') {
    const sk = cfg.stickman;
    pane.innerHTML = `
      <div class="card">
        <h3>Bentuk Stickman & Partikel <button class="danger" onclick="resetSection('stickman')">Reset</button></h3>
        <div class="grid2">
          <label>Warna Tubuh <input type="color" value="${sk.bodyColor}" oninput="setNested('stickman.bodyColor', this.value)" /></label>
          <label>Warna Rage Aura <input type="color" value="${sk.rageAuraColor}" oninput="setNested('stickman.rageAuraColor', this.value)" /></label>
          <label>Tebal Tulang (${sk.boneWidth}) <input type="range" min="2" max="12" step="0.2" value="${sk.boneWidth}" oninput="setNested('stickman.boneWidth', parseFloat(this.value)); renderEditor();" /></label>
          <label>Ukuran Kepala (${sk.headRadius}) <input type="range" min="5" max="16" step="0.5" value="${sk.headRadius}" oninput="setNested('stickman.headRadius', parseFloat(this.value)); renderEditor();" /></label>
          <label>Lebar Glow (${sk.glowWidth}) <input type="range" min="2" max="18" step="0.5" value="${sk.glowWidth}" oninput="setNested('stickman.glowWidth', parseFloat(this.value)); renderEditor();" /></label>
          <label>Blur Aura (${sk.glowBlur}) <input type="range" min="0" max="14" step="0.5" value="${sk.glowBlur}" oninput="setNested('stickman.glowBlur', parseFloat(this.value)); renderEditor();" /></label>
          <label>Skala Stickman (${sk.scaleMultiplier}x) <input type="range" min="0.7" max="1.5" step="0.05" value="${sk.scaleMultiplier}" oninput="setNested('stickman.scaleMultiplier', parseFloat(this.value)); renderEditor();" /></label>
          <label>Jumlah Partikel (${sk.auraParticleCount}) <input type="range" min="0" max="20" step="1" value="${sk.auraParticleCount}" oninput="setNested('stickman.auraParticleCount', parseInt(this.value)); renderEditor();" /></label>
          <label>Ukuran Partikel (${sk.auraParticleSize}) <input type="range" min="1" max="8" step="0.2" value="${sk.auraParticleSize}" oninput="setNested('stickman.auraParticleSize', parseFloat(this.value)); renderEditor();" /></label>
          <label>Partikel Ledakan Hit (${sk.hitBurstCount}) <input type="range" min="4" max="32" step="1" value="${sk.hitBurstCount}" oninput="setNested('stickman.hitBurstCount', parseInt(this.value)); renderEditor();" /></label>
          <label>Warna Batu Pijakan <div style="display:flex; gap:6px;"><input type="color" value="${sk.pedestalTopColor}" oninput="setNested('stickman.pedestalTopColor', this.value)" /><input type="color" value="${sk.pedestalBottomColor}" oninput="setNested('stickman.pedestalBottomColor', this.value)" /></div></label>
        </div>
      </div>`;
  }

  else if (currentTab === 'effects') {
    const fx = cfg.effects;
    pane.innerHTML = `
      <div class="card">
        <h3>Kustom Efek Visual (JPG / GIF / MP4) <button class="danger" onclick="resetSection('effects')">Reset</button></h3>
        <div class="grid2">
          <label>Mode Blending Efek
            <select onchange="setNested('effects.effectBlendMode', this.value)">
              <option value="screen" ${fx.effectBlendMode==='screen'?'selected':''}>Screen Glow (Hitam jadi Transparan ✨)</option>
              <option value="normal" ${fx.effectBlendMode==='normal'?'selected':''}>Normal (Solid / PNG Transparan)</option>
            </select>
          </label>
          <label>Skala Ukuran Efek (${fx.effectScale}x)
            <input type="range" min="0.5" max="2.5" step="0.1" value="${fx.effectScale}" oninput="setNested('effects.effectScale', parseFloat(this.value)); renderEditor();" />
          </label>
          ${mediaPickerRow('Efek Aura Karakter (JPG/GIF/MP4)', 'effects', 'image/*,video/mp4', 'effects.auraEffect', fx.auraEffect)}
          ${mediaPickerRow('Efek Basic Attack (JPG/GIF/MP4)', 'effects', 'image/*,video/mp4', 'effects.attackEffect', fx.attackEffect)}
          ${mediaPickerRow('Efek Skill 2 Elemen (JPG/GIF/MP4)', 'effects', 'image/*,video/mp4', 'effects.skill2Effect', fx.skill2Effect)}
          ${mediaPickerRow('Efek Rage Mode (JPG/GIF/MP4)', 'effects', 'image/*,video/mp4', 'effects.rageEffect', fx.rageEffect)}
          ${mediaPickerRow('Efek Hit / Ledakan Dampak (JPG/GIF/MP4)', 'effects', 'image/*,video/mp4', 'effects.hitEffect', fx.hitEffect)}
        </div>
      </div>`;
  }

  else if (currentTab === 'audio') {
    const au = cfg.audio;
    const audioRow = (title, key, val) => `
      <div class="list-item" style="flex-direction:column; align-items:stretch;">
        <div style="display:flex; justify-content:space-between; align-items:center;">
          <strong>${title}</strong>
          <span class="badge">${val ? val.split('/').pop() : 'Synth Bawaan'}</span>
        </div>
        <div style="display:flex; gap:6px; margin-top:6px;">
          <select onchange="setNested('audio.${key}', this.value); renderEditor();">
            <option value="">-- Gunakan Audio Bawaan Game --</option>
            ${(media.audio||[]).map(a => `<option value="${a}" ${val===a?'selected':''}>${a}</option>`).join('')}
          </select>
          <button class="blue" onclick="uploadMedia('audio', 'audio/mpeg,audio/wav,.mp3,.wav', p => setNested('audio.${key}', p))">Upload MP3</button>
          <button class="danger" onclick="setNested('audio.${key}', ''); renderEditor();">Remove</button>
        </div>
        ${val ? `<audio controls src="/media/audio/${val.split('/').pop()}" style="width:100%; margin-top:6px; height:32px;"></audio>` : ''}
      </div>`;
    pane.innerHTML = `
      <div class="card">
        <h3>Musik Latar & SFX Kustom (MP3 / WAV) <button class="danger" onclick="resetSection('audio')">Reset</button></h3>
        ${audioRow('🎵 Musik Latar Utama (BGM)', 'bgmMp3', au.bgmMp3)}
        ${audioRow('👊 Efek Suara Pukulan / Hit', 'hitMp3', au.hitMp3)}
        ${audioRow('💨 Efek Suara Dash', 'dashMp3', au.dashMp3)}
        ${audioRow('⚡ Efek Suara Skill 2', 'skillMp3', au.skillMp3)}
        ${audioRow('🔥 Efek Suara Rage Mode', 'rageMp3', au.rageMp3)}
      </div>`;
  }

  else if (currentTab === 'maps') {
    pane.innerHTML = `
      <div class="card">
        <h3>Manajemen Map / Latar Game <button class="ok" onclick="createNewMap()">+ Create Map</button></h3>
        <label style="margin-bottom:10px;">Map Default
          <select onchange="cfg.defaultMapId = this.value; renderPreview();">
            ${cfg.maps.map(m => `<option value="${m.id}" ${cfg.defaultMapId===m.id?'selected':''}>${m.nameId}</option>`).join('')}
          </select>
        </label>
        ${cfg.maps.map((m, idx) => `
          <div class="card" style="background:var(--panel2);">
            <h3>
              <span>🗺️ ${m.nameId}</span>
              <div style="display:flex; gap:6px;">
                <button onclick="renameMap(${idx})">✏️ Rename</button>
                ${cfg.maps.length > 1 ? `<button class="danger" onclick="deleteMap(${idx})">🗑️ Delete</button>` : ''}
              </div>
            </h3>
            <div class="grid3">
              <label>Nama ID <input type="text" value="${m.nameId}" oninput="cfg.maps[${idx}].nameId=this.value; renderPreview();" /></label>
              <label>Name EN <input type="text" value="${m.nameEn}" oninput="cfg.maps[${idx}].nameEn=this.value;" /></label>
              <label>Tipe Map
                <select onchange="cfg.maps[${idx}].type=this.value; renderEditor(); renderPreview();">
                  <option value="procedural_mountain" ${m.type==='procedural_mountain'?'selected':''}>Puncak Mahameru</option>
                  <option value="procedural_temple" ${m.type==='procedural_temple'?'selected':''}>Candi Nusantara</option>
                  <option value="procedural_volcano" ${m.type==='procedural_volcano'?'selected':''}>Kawah Senja</option>
                  <option value="gradient" ${m.type==='gradient'?'selected':''}>Gradien Kustom</option>
                  <option value="image" ${m.type==='image'?'selected':''}>Gambar/GIF/MP4</option>
                </select>
              </label>
              <label>Langit Atas <input type="color" value="${m.skyTopColor}" oninput="cfg.maps[${idx}].skyTopColor=this.value; renderPreview();" /></label>
              <label>Langit Bawah <input type="color" value="${m.skyBottomColor}" oninput="cfg.maps[${idx}].skyBottomColor=this.value; renderPreview();" /></label>
              <label>Lantai & Garis <div style="display:flex; gap:6px;"><input type="color" value="${m.groundColor}" oninput="cfg.maps[${idx}].groundColor=this.value; renderPreview();" /><input type="color" value="${m.groundLineColor}" oninput="cfg.maps[${idx}].groundLineColor=this.value; renderPreview();" /></div></label>
              ${mediaPickerRow('Latar Map (JPG/PNG/GIF/MP4)', 'images', 'image/*,video/mp4', `maps.${idx}.imagePath`, m.imagePath)}
            </div>
          </div>
        `).join('')}
      </div>`;
  }

  else if (currentTab === 'hud') {
    const hd = cfg.hud;
    pane.innerHTML = `
      <div class="card">
        <h3>Model Bar Darah & Profil <button class="danger" onclick="resetSection('hud')">Reset</button></h3>
        <div class="grid2">
          <label>Model Bar Darah
            <select onchange="setNested('hud.healthBarStyle', this.value)">
              <option value="gradient" ${hd.healthBarStyle==='gradient'?'selected':''}>Gradient Klasik</option>
              <option value="segmented" ${hd.healthBarStyle==='segmented'?'selected':''}>Segmented</option>
              <option value="solid" ${hd.healthBarStyle==='solid'?'selected':''}>Solid</option>
              <option value="neon" ${hd.healthBarStyle==='neon'?'selected':''}>Neon Glow</option>
            </select>
          </label>
          <label>Bentuk Frame Profil
            <select onchange="setNested('hud.profileShape', this.value)">
              <option value="circle" ${hd.profileShape==='circle'?'selected':''}>Lingkaran</option>
              <option value="roundedSquare" ${hd.profileShape==='roundedSquare'?'selected':''}>Kotak Tumpul</option>
              <option value="diamond" ${hd.profileShape==='diamond'?'selected':''}>Berlian</option>
            </select>
          </label>
          <label>Tinggi Bar (${hd.healthBarHeight}) <input type="range" min="12" max="34" step="1" value="${hd.healthBarHeight}" oninput="setNested('hud.healthBarHeight', parseFloat(this.value)); renderEditor();" /></label>
          <label>Radius Bar (${hd.healthBarRadius}) <input type="range" min="0" max="18" step="1" value="${hd.healthBarRadius}" oninput="setNested('hud.healthBarRadius', parseFloat(this.value)); renderEditor();" /></label>
          <label>Ukuran Profil (${hd.profileSize}) <input type="range" min="26" max="52" step="1" value="${hd.profileSize}" oninput="setNested('hud.profileSize', parseFloat(this.value)); renderEditor();" /></label>
          <label>Angka HP <select onchange="setNested('hud.showHpNumber', this.value==='true')"><option value="true" ${hd.showHpNumber?'selected':''}>Tampilkan</option><option value="false" ${!hd.showHpNumber?'selected':''}>Sembunyikan</option></select></label>
          <label>Border Bar <input type="color" value="${hd.healthBarBorderColor}" oninput="setNested('hud.healthBarBorderColor', this.value)" /></label>
          <label>BG Bar <input type="color" value="${hd.healthBarBgColor}" oninput="setNested('hud.healthBarBgColor', this.value)" /></label>
          <label>HP Tinggi <input type="color" value="${hd.healthColorHigh}" oninput="setNested('hud.healthColorHigh', this.value)" /></label>
          <label>HP Sedang <input type="color" value="${hd.healthColorMid}" oninput="setNested('hud.healthColorMid', this.value)" /></label>
          <label>HP Sekarat <input type="color" value="${hd.healthColorLow}" oninput="setNested('hud.healthColorLow', this.value)" /></label>
          <label>BG Profil <input type="color" value="${hd.profileBgColor}" oninput="setNested('hud.profileBgColor', this.value)" /></label>
        </div>
      </div>`;
  }

  else if (currentTab === 'versions') {
    pane.innerHTML = `
      <div class="card">
        <h3>Manajemen Versi (Create, Rename, Delete, Downgrade) <button class="blue" onclick="promptSnapshot()">+ Snapshot Baru</button></h3>
        ${versions.map(v => `
          <div class="list-item">
            <div>
              <strong style="color:#f59e0b;">${v.label}</strong> <span class="badge">${v.createdAt}</span>
              <div style="font-size:11.5px; color:#9ca3af;">${v.notes || ''}</div>
            </div>
            <div style="display:flex; gap:6px;">
              <button class="blue" onclick="restoreVersion('${v.id}', '${v.label}')">⏪ Downgrade</button>
              <button onclick="renameVersion('${v.id}', '${v.label}')">✏️</button>
              <button class="danger" onclick="deleteVersion('${v.id}')">🗑️</button>
            </div>
          </div>
        `).join('')}
      </div>`;
  }

  else if (currentTab === 'media') {
    const section = (title, folder, items) => `
      <div class="card">
        <h3>${title}</h3>
        ${items.length === 0 ? '<p style="color:#9ca3af;font-size:12px;">Kosong.</p>' : items.map(p => {
          const fn = p.split('/').pop();
          const isAudio = folder === 'audio';
          const isVideo = fn.toLowerCase().endsWith('.mp4');
          return `
            <div class="list-item">
              <div style="display:flex; align-items:center; gap:10px; flex:1;">
                ${isAudio ? `<audio controls src="/media/${folder}/${fn}" style="height:30px;"></audio>` :
                  (isVideo ? `<video src="/media/${folder}/${fn}" autoplay loop muted style="width:64px;height:40px;object-fit:cover;border-radius:4px;"></video>` :
                  `<img src="/media/${folder}/${fn}" style="width:64px;height:40px;object-fit:cover;border-radius:4px;" />`)}
                <span style="font-size:12px;">${fn}</span>
              </div>
              <button class="danger" onclick="deleteMedia('${folder}', '${fn}')">Remove</button>
            </div>`;
        }).join('')}
      </div>`;
    pane.innerHTML = section('🖼️ Gambar & Map (images/)', 'images', media.images || []) +
      section('✨ Efek Visual (effects/)', 'effects', media.effects || []) +
      section('🎵 Audio MP3/WAV (audio/)', 'audio', media.audio || []);
  }
}

function createNewMap() {
  cfg.maps.push({
    id: 'map_' + Date.now(), nameId: 'Map Adat ' + (cfg.maps.length + 1), nameEn: 'Custom Map ' + (cfg.maps.length + 1),
    type: 'gradient', skyTopColor: '#1e1b4b', skyBottomColor: '#f43f5e', groundColor: '#18181b', groundLineColor: '#fb7185', imagePath: ''
  });
  renderEditor(); renderPreview();
}
function renameMap(idx) {
  const next = prompt('Nama baru map:', cfg.maps[idx].nameId);
  if (next && next.trim()) { cfg.maps[idx].nameId = cfg.maps[idx].nameEn = next.trim(); renderEditor(); renderPreview(); }
}
function deleteMap(idx) {
  if (!confirm('Hapus map ini?')) return;
  const rm = cfg.maps.splice(idx, 1)[0];
  if (cfg.defaultMapId === rm.id) cfg.defaultMapId = cfg.maps[0].id;
  renderEditor(); renderPreview();
}
async function promptSnapshot() {
  const label = prompt('Nama Snapshot:', 'v1.' + (versions.length + 1) + '.0');
  if (!label) return;
  const notes = prompt('Catatan:', 'Update mod Nusantara');
  await saveConfig(true);
  await fetch('/api/version/create', {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify({label, notes:notes||''})});
  await fetchAll(); toast('📸 Snapshot dibuat!');
}
async function restoreVersion(id, label) {
  if (!confirm('Downgrade ke ' + label + '?')) return;
  await fetch('/api/version/restore', {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify({id})});
  await fetchAll(); toast('⏪ Downgrade sukses!');
}
async function renameVersion(id, oldLabel) {
  const label = prompt('Rename versi:', oldLabel);
  if (!label) return;
  await fetch('/api/version/rename', {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify({id, label})});
  await fetchAll();
}
async function deleteVersion(id) {
  if (!confirm('Hapus versi ini?')) return;
  await fetch('/api/version/delete', {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify({id})});
  await fetchAll();
}
async function deleteMedia(folder, filename) {
  if (!confirm('Hapus ' + filename + '?')) return;
  await fetch('/api/delete_media', {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify({folder, filename})});
  await fetchAll();
}
async function resetSection(section) {
  if (!confirm('Reset "' + section + '" ke default?')) return;
  await fetch('/api/reset', {method:'POST', headers:{'Content-Type':'application/json'}, body:JSON.stringify({section})});
  await fetchAll(); toast('♻️ Reset berhasil');
}
function exportJson() {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([JSON.stringify(cfg, null, 2)], {type:'application/json'}));
  a.download = 'nusantara_mod_' + (cfg.version||'pack') + '.json';
  a.click();
}
function importJson(ev) {
  const f = ev.target.files[0]; if (!f) return;
  const r = new FileReader();
  r.onload = async () => { try { cfg = JSON.parse(r.result); await saveConfig(true); await fetchAll(); toast('⬆️ Import sukses!'); } catch { toast('❌ JSON tidak valid', true); } };
  r.readAsText(f);
}

function renderPreview() {
  if (!cfg) return;
  const cvs = document.getElementById('previewCanvas'), ctx = cvs.getContext('2d');
  const w = cvs.width, h = cvs.height, mode = document.getElementById('previewModeSelect').value;
  ctx.clearRect(0, 0, w, h);

  if (mode === 'home') {
    const hm = cfg.home;
    const grd = ctx.createLinearGradient(0, 0, 0, h);
    grd.addColorStop(0, hm.backgroundColor1); grd.addColorStop(1, hm.backgroundColor2);
    ctx.fillStyle = grd; ctx.fillRect(0, 0, w, h);
    ctx.font = `900 ${hm.logoTitleSize * 0.9}px sans-serif`; ctx.textAlign = 'center';
    ctx.lineWidth = 6; ctx.strokeStyle = hm.logoStrokeColor; ctx.strokeText(hm.logoTitle, w/2, 105);
    ctx.fillStyle = hm.logoTitleColor; ctx.fillText(hm.logoTitle, w/2, 105);
    ctx.fillStyle = hm.logoBannerColor; ctx.fillRect(w/2 - 90, 114, 180, 24);
    ctx.fillStyle = '#fff'; ctx.font = 'bold 14px sans-serif'; ctx.fillText(hm.logoSubtitle, w/2, 131);
    [{t:hm.playText,p:true,y:170},{t:hm.settingsText,p:false,y:220},{t:hm.aboutText,p:false,y:270}].forEach(b => {
      ctx.fillStyle = b.p ? hm.buttonPrimaryBgColor : hm.buttonBgColor;
      ctx.strokeStyle = b.p ? hm.buttonPrimaryBorderColor : hm.buttonBorderColor;
      ctx.lineWidth = hm.buttonBorderWidth;
      ctx.beginPath(); ctx.roundRect(w/2 - 95, b.y, 190, 36, hm.buttonBorderRadius); ctx.fill(); ctx.stroke();
      ctx.fillStyle = hm.buttonTextColor; ctx.font = 'bold 15px sans-serif'; ctx.fillText(b.t, w/2, b.y + 23);
    });
  } else {
    const map = cfg.maps.find(m => m.id === cfg.defaultMapId) || cfg.maps[0];
    const grd = ctx.createLinearGradient(0, 0, 0, h);
    grd.addColorStop(0, map.skyTopColor); grd.addColorStop(1, map.skyBottomColor);
    ctx.fillStyle = grd; ctx.fillRect(0, 0, w, h);
    const gy = h * 0.80;
    ctx.fillStyle = map.groundColor; ctx.fillRect(0, gy, w, h - gy);
    ctx.strokeStyle = map.groundLineColor; ctx.lineWidth = 3;
    ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(w, gy); ctx.stroke();

    if (mode === 'battle') {
      const hd = cfg.hud, barW = 200, pSize = hd.profileSize * 0.85;
      ctx.fillStyle = hd.profileBgColor; ctx.strokeStyle = cfg.elementSelect.elements.api.primaryColor; ctx.lineWidth = hd.profileBorderWidth;
      ctx.beginPath();
      if (hd.profileShape === 'circle') ctx.arc(36, 30, pSize/2, 0, Math.PI*2);
      else ctx.roundRect(36-pSize/2, 30-pSize/2, pSize, pSize, 6);
      ctx.fill(); ctx.stroke();
      ctx.fillStyle = hd.healthBarBgColor; ctx.strokeStyle = hd.healthBarBorderColor; ctx.lineWidth = hd.healthBarBorderWidth;
      ctx.beginPath(); ctx.roundRect(62, 30-hd.healthBarHeight/2, barW, hd.healthBarHeight, hd.healthBarRadius); ctx.fill(); ctx.stroke();
      const hg = ctx.createLinearGradient(62, 0, 62+barW*0.75, 0);
      hg.addColorStop(0, hd.healthColorLow); hg.addColorStop(0.5, hd.healthColorMid); hg.addColorStop(1, hd.healthColorHigh);
      ctx.fillStyle = hg;
      ctx.beginPath(); ctx.roundRect(64, 32-hd.healthBarHeight/2, barW*0.75, hd.healthBarHeight-4, Math.max(0, hd.healthBarRadius-2)); ctx.fill();
    }

    const sk = cfg.stickman;
    const drawStick = (cx, col) => {
      ctx.save(); ctx.translate(cx, gy); ctx.scale(sk.scaleMultiplier, sk.scaleMultiplier);
      ctx.shadowColor = col; ctx.shadowBlur = sk.glowBlur * 2;
      ctx.strokeStyle = sk.bodyColor; ctx.lineWidth = sk.boneWidth; ctx.lineCap = 'round';
      ctx.beginPath();
      ctx.moveTo(0,-35); ctx.lineTo(-14,0); ctx.moveTo(0,-35); ctx.lineTo(14,0);
      ctx.moveTo(0,-35); ctx.lineTo(2,-66); ctx.moveTo(2,-62); ctx.lineTo(22,-52); ctx.moveTo(2,-62); ctx.lineTo(-12,-52);
      ctx.stroke();
      ctx.fillStyle = sk.bodyColor; ctx.beginPath(); ctx.arc(3,-80,sk.headRadius,0,Math.PI*2); ctx.fill();
      ctx.shadowBlur = 0; ctx.fillStyle = col;
      for (let i=0; i<sk.auraParticleCount; i++) {
        const px = Math.sin(animTick * sk.auraParticleSpeed + i) * 20;
        const py = -15 - ((animTick * 20 * sk.auraParticleSpeed + i * 17) % 70);
        ctx.beginPath(); ctx.arc(px, py, sk.auraParticleSize, 0, Math.PI*2); ctx.fill();
      }
      ctx.restore();
    };
    drawStick(mode === 'stickman' ? w/2 : 180, cfg.elementSelect.elements.api.primaryColor);
    if (mode === 'battle') drawStick(460, cfg.elementSelect.elements.petir.primaryColor);
  }
}

setInterval(() => { animTick += 0.05; renderPreview(); }, 60);
fetchAll();
</script>
</body>
</html>
"""


class StudioHandler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass

    def _send_json(self, code, obj):
        body = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _read_json(self):
        length = int(self.headers.get("Content-Length", 0))
        return json.loads(self.rfile.read(length).decode("utf-8"))

    def do_GET(self):
        if self.path == "/":
            body = HTML_PAGE.encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/api/config":
            media = {
                folder: sorted(
                    [f"assets/mod/{folder}/{f}" for f in os.listdir(d) if not f.startswith(".")]
                )
                for folder, d in FOLDER_MAP.items()
            }
            self._send_json(200, {
                "config": load_config(),
                "versions": load_versions_meta(),
                "media": media,
                "hasFfmpeg": shutil.which("ffmpeg") is not None,
            })
        elif self.path.startswith("/media/"):
            parts = self.path[len("/media/"):].split("/", 1)
            if len(parts) == 2 and parts[0] in FOLDER_MAP:
                fname = os.path.basename(unquote(parts[1]))
                fpath = os.path.join(FOLDER_MAP[parts[0]], fname)
                if os.path.isfile(fpath):
                    with open(fpath, "rb") as f:
                        data = f.read()
                    ext = fname.lower().split(".")[-1]
                    mimes = {
                        "png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg",
                        "gif": "image/gif", "webp": "image/webp", "mp4": "video/mp4",
                        "mp3": "audio/mpeg", "wav": "audio/wav",
                    }
                    self.send_response(200)
                    self.send_header("Content-Type", mimes.get(ext, "application/octet-stream"))
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return
            self.send_error(404)
        else:
            self.send_error(404)

    def do_POST(self):
        try:
            data = self._read_json()
        except Exception as e:
            self._send_json(400, {"error": str(e)})
            return

        if self.path == "/api/config":
            save_config(data)
            self._send_json(200, {"ok": True})

        elif self.path == "/api/upload_media":
            folder = data.get("folder", "images")
            target_dir = FOLDER_MAP.get(folder, IMG_DIR)
            raw_name = data.get("filename", "asset.png")
            clean_name = re.sub(r"[^a-zA-Z0-9._-]", "_", raw_name)
            ts = datetime.datetime.now().strftime("%H%M%S")
            final_name = f"{ts}_{clean_name}"
            out_path = os.path.join(target_dir, final_name)
            with open(out_path, "wb") as f:
                f.write(base64.b64decode(data["dataBase64"]))

            note = None
            # Auto-convert MP4 into looping GIF so Flutter renders it natively across Android/iOS/Desktop
            if final_name.lower().endswith(".mp4") and folder in ("images", "effects"):
                if shutil.which("ffmpeg"):
                    gif_name = os.path.splitext(final_name)[0] + ".gif"
                    gif_path = os.path.join(target_dir, gif_name)
                    try:
                        subprocess.run(
                            ["ffmpeg", "-y", "-i", out_path, "-vf", "fps=16,scale=480:-1:flags=lanczos", "-loop", "0", gif_path],
                            check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                        )
                        final_name = gif_name
                        note = f"🎬 MP4 dikonversi ke looping GIF untuk in-game: {gif_name}"
                    except Exception:
                        note = "⚠️ Gagal konversi MP4 dengan ffmpeg; simpan mentah."
                else:
                    note = "⚠️ ffmpeg tidak terpasang. Install ffmpeg agar MP4 otomatis jadi animasi di game."

            self._send_json(200, {"path": f"assets/mod/{folder}/{final_name}", "note": note})

        elif self.path == "/api/delete_media":
            folder = data.get("folder", "images")
            target_dir = FOLDER_MAP.get(folder, IMG_DIR)
            fname = os.path.basename(data.get("filename", ""))
            fpath = os.path.join(target_dir, fname)
            if os.path.isfile(fpath):
                os.remove(fpath)
            self._send_json(200, {"ok": True})

        elif self.path == "/api/version/create":
            entry = create_snapshot(data.get("label", "v1.x"), data.get("notes", ""))
            cfg = load_config()
            cfg["version"] = entry["label"]
            save_config(cfg)
            self._send_json(200, {"entry": entry})

        elif self.path == "/api/version/rename":
            vid = data.get("id")
            new_label = data.get("label", "").strip()
            meta = load_versions_meta()
            for v in meta:
                if v["id"] == vid and new_label:
                    v["label"] = new_label
            save_versions_meta(meta)
            self._send_json(200, {"ok": True})

        elif self.path == "/api/version/delete":
            vid = data.get("id")
            meta = load_versions_meta()
            kept = []
            for v in meta:
                if v["id"] == vid:
                    sp = os.path.join(HIST_DIR, v["file"])
                    if os.path.isfile(sp):
                        os.remove(sp)
                else:
                    kept.append(v)
            save_versions_meta(kept)
            self._send_json(200, {"ok": True})

        elif self.path == "/api/version/restore":
            vid = data.get("id")
            meta = load_versions_meta()
            target = next((v for v in meta if v["id"] == vid), None)
            if not target:
                self._send_json(404, {"error": "Version not found"})
                return
            snap_path = os.path.join(HIST_DIR, target["file"])
            if not os.path.isfile(snap_path):
                self._send_json(404, {"error": "Snapshot file missing"})
                return
            create_snapshot(f"auto-backup-{datetime.datetime.now().strftime('%H%M%S')}", "Backup otomatis sebelum downgrade")
            with open(snap_path, "r", encoding="utf-8") as f:
                restored_cfg = json.load(f)
            restored_cfg["version"] = target["label"]
            save_config(restored_cfg)
            self._send_json(200, {"ok": True})

        elif self.path == "/api/reset":
            section = data.get("section", "ALL")
            if section == "ALL":
                save_config(copy.deepcopy(FACTORY_DEFAULT_CONFIG))
            else:
                cfg = load_config()
                if section in FACTORY_DEFAULT_CONFIG:
                    cfg[section] = copy.deepcopy(FACTORY_DEFAULT_CONFIG[section])
                    save_config(cfg)
            self._send_json(200, {"ok": True})

        else:
            self._send_json(404, {"error": "Unknown endpoint"})


def main():
    port = 8765
    server = ThreadingHTTPServer(("127.0.0.1", port), StudioHandler)
    url = f"http://127.0.0.1:{port}"
    print(f"\n🔥 Nusantara Champions Mod Studio berjalan di: {url}")
    print("Tekan Ctrl+C untuk berhenti.\n")
    threading.Timer(0.6, lambda: webbrowser.open(url)).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStudio ditutup.")
        server.server_close()


if __name__ == "__main__":
    main()
