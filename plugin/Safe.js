function plain(value) {
  return String(value || "").replace(/</g,"‹").replace(/>/g,"›").replace(/&/g,"＆").replace(/[\x00-\x1f]/g," ").slice(0,120)
}
