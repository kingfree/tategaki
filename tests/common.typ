// tategaki 排印測試的公共斷言與量測工具。
//
// 豎排下，內容在「轉置座標系」裡佈局：`measure` 回傳的 width 是沿行方向的長度
// （頁面上自上而下），height 是行的厚度（頁面上自右向左的列寬）。
// 頁面層最後把整個區域順時針轉 90°，所以頁面上的「寬高」與 `measure` 的結果互換。
//
// 測試的約定：斷言失敗就 `panic`，編譯不過 = 測試不過。測試檔可以沒有可見輸出，
// 重點是編譯成功；量測結果用 `measure-log` 寫成 `metadata`，由
// `typst query <file> "<tategaki-measure>"` 讀出。
//
// 注意：`vmeasure` / `em` / `page-geometry` / `text-context` 裡讀的是 contextual 值
// （`measure`、`text.size`、`page.width`…），**必須在 `context { … }` 裡呼叫**；
// 它們自己不再包 `context`（嵌套的 `context` 不會被外層求值）。

/// 斷言失敗。
#let fail(msg) = panic("tategaki test failed: " + msg)

/// 條件必須為真。
#let assert-true(cond, msg: "condition is false") = {
  if not cond { fail(msg) }
}

/// 兩個值必須相等。
#let assert-eq(a, b, msg: "values differ") = {
  if a != b { fail(msg + ": " + repr(a) + " != " + repr(b)) }
}

/// 兩個長度必須在容差內相等（`tol` 是長度）。
#let assert-near(a, b, tol: 0.05pt, msg: "values differ") = {
  if calc.abs(a - b) > tol {
    fail(msg + ": " + repr(a) + " vs " + repr(b) + " (tol " + repr(tol) + ")")
  }
}

/// 兩個以 pt 為單位的數字（`vmeasure` 的回傳值）必須在容差內相等。
#let assert-near-pt(a, b, tol: 0.05, msg: "values differ") = {
  if calc.abs(a - b) > tol {
    fail(msg + ": " + repr(a) + "pt vs " + repr(b) + "pt (tol " + repr(tol) + ")")
  }
}

/// 把長度換成以 pt 為單位的數字（`typst query` 只吃 JSON 友好的值）。
#let to-pt(len) = len / 1pt

/// 當前字號（1em = 1zw），以 pt 為單位。要在 `context` 裡呼叫。
#let em() = to-pt(text.size)

/// 在當前上下文裡量內容，回傳 `(沿行, 厚)`，兩者都是以 pt 為單位的數字；
/// 橫排時就是 `(寬, 高)`。要在 `context` 裡呼叫。
#let vmeasure(body) = {
  let s = measure(body)
  (to-pt(s.width), to-pt(s.height))
}

/// 頁面尺寸（pt）與頁邊距（`repr`，因為 `page.margin` 在 context 裡是相對長度）。
/// 要在 `context` 裡呼叫。
#let page-geometry() = (
  width: to-pt(page.width),
  height: to-pt(page.height),
  margin: repr(page.margin),
)

/// 當前語言 / 地區 / 字號（pt）。要在 `context` 裡呼叫。
#let text-context() = (lang: text.lang, region: text.region, size: to-pt(text.size))

/// 記一條量測結果（不可見），之後用
/// `typst query <file> "<tategaki-measure>"` 讀出來。
/// `value` 裡的長度請先過 `to-pt`。
#let measure-log(name, value) = [#metadata((name: name, value: value)) <tategaki-measure>]
