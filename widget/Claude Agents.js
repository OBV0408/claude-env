// Home Screen widget for Scriptable (iPhone, iPad; macOS shows iPhone widgets on the desktop too).
// Reads claude-agents.json, which scripts/agent-usage.py publishes from Claude Code's hooks.
const pair = (light, dark) => Color.dynamic(new Color(light), new Color(dark));
const GROUND = pair("#FFFFFF", "#16181D");
const INK = pair("#15171C", "#F3F4F6");
const SOFT = pair("#5D6470", "#A0A7B4");
const TRACK = pair("#E6E8EC", "#30343D");
const LIVE = pair("#0F7B53", "#4CD69B");
const HOT = pair("#B3400E", "#FF9A62");

const QUIET_MS = 10 * 60 * 1000; // a busy agent silent for this long is stuck, on a long job, or its Mac is asleep
const family = config.widgetFamily ?? "large";
const short = n => n >= 1e9 ? (n / 1e9).toFixed(1) + "B" : n >= 1e6 ? (n / 1e6).toFixed(1) + "M" : n >= 1e3 ? Math.round(n / 1e3) + "K" : String(n);
const percent = share => share > 0 && share < 0.01 ? "<1%" : Math.round(share * 100) + "%";
const clock = ms => new Date(ms).toLocaleTimeString([], { hour: "numeric", minute: "2-digit" }); // stays true however late iOS redraws
const stateOf = a => !a.busy ? "done" : Date.now() - a.at > QUIET_MS ? "quiet" : "working";

const stepOf = a => ({ working: a.doing || "Thinking", quiet: "Quiet since " + clock(a.at), done: "Finished " + clock(a.at) })[stateOf(a)];

async function load() {
  const fm = FileManager.iCloud();
  const path = fm.joinPath(fm.documentsDirectory(), "claude-agents.json");
  if (!fm.fileExists(path)) return null;
  await fm.downloadFileFromiCloud(path);
  const data = JSON.parse(fm.readString(path));
  // The file covers one day; after midnight yesterday's numbers are not today's.
  const today = new Date(data.at).toDateString() === new Date().toDateString();
  return today ? data : { ...data, agents: [], tokens: 0, count: 0 };
}

function text(parent, value, size, color, weight = "regular") {
  const t = parent.addText(value);
  t.font = Font[weight + "SystemFont"](size);
  t.textColor = color;
  t.lineLimit = 1;
  return t;
}

function icon(parent, name, size, color) {
  const i = parent.addImage(SFSymbol.named(name).image);
  i.imageSize = new Size(size, size);
  i.tintColor = color;
}

function bar(parent, share, width, color) {
  const track = parent.addStack();
  track.size = new Size(width, 5);
  track.cornerRadius = 2.5;
  track.backgroundColor = TRACK;
  const fill = track.addStack();
  fill.size = new Size(Math.max(share > 0 ? 5 : 0, width * share), 5);
  fill.cornerRadius = 2.5;
  fill.backgroundColor = color;
  track.addSpacer();
}

function row(parent, a, warn) {
  const state = stateOf(a);
  const r = parent.addStack();
  r.centerAlignContent();
  icon(r, { working: "circle.fill", quiet: "pause.circle", done: "checkmark.circle" }[state], 13, state === "working" ? LIVE : SOFT);
  r.addSpacer(9);

  const words = r.addStack();
  words.layoutVertically();
  text(words, a.title, 14, INK, "semibold");
  words.addSpacer(2);
  text(words, stepOf(a), 12, SOFT);
  r.addSpacer();
  r.addSpacer(8);

  const use = r.addStack();
  use.layoutVertically();
  use.size = new Size(84, 0);
  const top = use.addStack();
  top.size = new Size(84, 0);
  text(top, percent(a.share), 13, INK, "semibold");
  top.addSpacer();
  text(top, short(a.context) + " ctx", 11, a.context >= warn ? HOT : SOFT);
  use.addSpacer(4);
  bar(use, a.share, 84, a.context >= warn ? HOT : LIVE);
}

function build(data) {
  const w = new ListWidget();
  w.url = "https://claude.ai/code";
  w.refreshAfterDate = new Date(Date.now() + 5 * 60 * 1000); // a wish: iOS decides, usually every 5 to 15 min
  const lock = family.startsWith("accessory");
  if (!lock) {
    w.backgroundColor = GROUND;
    w.setPadding(16, 16, 14, 16);
  }

  if (!data) {
    text(w, "No agents yet", 17, INK, "semibold");
    w.addSpacer(4);
    text(w, "Shows up when Claude Code runs on your Mac", 12, SOFT).lineLimit = 3;
    return w;
  }

  const working = data.agents.filter(a => stateOf(a) === "working");
  const lead = working.length ? `${working.length} working` : "All quiet";
  if (family === "accessoryInline") {
    w.addText(`${lead}, ${short(data.tokens)} tokens`);
    return w;
  }
  if (lock) {
    text(w, lead, 15, Color.white(), "semibold");
    if (working[0] && family === "accessoryRectangular") text(w, working[0].title, 13, Color.white());
    text(w, short(data.tokens) + (family === "accessoryCircular" ? "" : " tokens today"), 13, Color.white());
    return w;
  }

  if (family === "small") {
    text(w, lead, 20, working.length ? LIVE : INK, "bold").minimumScaleFactor = 0.7;
    w.addSpacer(6);
    const top = data.agents[0];
    if (top) {
      text(w, top.title, 13, INK, "semibold").lineLimit = 2;
      text(w, stepOf(top), 12, SOFT);
    }
    w.addSpacer();
    text(w, short(data.tokens), 20, INK, "bold");
    text(w, "tokens today", 12, SOFT);
    return w;
  }

  const head = w.addStack();
  head.bottomAlignContent();
  text(head, lead, 20, working.length ? LIVE : INK, "bold");
  head.addSpacer();
  text(head, short(data.tokens), 20, INK, "bold");
  text(head, " tokens today", 12, SOFT);
  w.addSpacer(family === "medium" ? 10 : 14);

  const shown = data.agents.slice(0, family === "medium" ? 2 : 6);
  shown.forEach((a, i) => {
    if (i) w.addSpacer(family === "medium" ? 9 : 12);
    row(w, a, data.warn);
  });
  if (!shown.length) text(w, "No agents have run today", 14, SOFT);
  w.addSpacer();

  const foot = w.addStack();
  const more = data.count - shown.length;
  if (more > 0) text(foot, `${more} more today`, 11, SOFT);
  foot.addSpacer();
  text(foot, "Updated " + clock(data.at), 11, SOFT);
  return w;
}

const widget = build(await load());
if (config.runsInWidget) Script.setWidget(widget);
else await widget.presentLarge();
Script.complete();
