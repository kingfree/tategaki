// 《大學章句》（四庫全書本）—— tategaki 古籍预设（`presets/guji.typ`）样张
//
// 文本来源（都由 web_fetch / 本机代理抓取，未经记忆补字）：
//
// - 正文、序、夹注、句读：维基文库「大學章句 (四庫全書本)」
//   https://zh.wikisource.org/wiki/大學章句_(四庫全書本)
//   （该页是 `文淵閣四庫全書 0197冊.djvu` 葉12a–葉44b 的校对本转录；夹注在 HTML 里是
//   `<small class="sfrac">` 的两小列，缩进是 `inline-size: Nem` 的 span，本文件按这两样
//   还原成 `guji-jiazhu` 与 `guji-taitou`。）
// - 分章 / 句读交叉核对：识典古籍「四書章句集注四」SK0540
//   https://www.shidianguji.com/zh/book/SK0540/chapter/1lxjdl3efd7vy
//   （该站把《大學》拆成 5 章，链式抓取取全；它的转录**没有夹注**，只有经文 + 传文 +
//   章旨 + 现代标点，所以夹注只能以维基文库为准。）
//
// 版式参数见文件末尾注释与 `daxue-notes.md`。
//
// 编译：
//   typst-vertical compile examples/guji-samples/daxue-zhangju.typ \
//     "examples/out/guji/daxue/daxue-{p}.png" --format png --ppi 200 \
//     --root <tategaki> --font-path <tategaki>/bench/fonts --font-path <fonts-local>

#import "../../presets/guji.typ": *

// ── 本地 helper（预设缺功能时的兜底，见 daxue-notes.md「需要 lead 做的事」）──────────
//
// 注意：typst 的代码块只保留**最后一个**表达式的值，中间的 content 语句会被丢掉，
// 所以这里凡是要拼多段内容的地方都显式 `.join()`。

/// 把一组 content 拼成一段（数组 → content）。
#let daxue-flow(a) = a.join()

/// 安全 join：typst 的 `array.join()` 对空数组返回 `none`，这里退回空串。
#let daxue-join(a) = if a.len() == 0 { "" } else { a.join() }

/// 安全切片 join：`cs.slice(a, b)` 为空时返回空串而不是 `none`。
#let daxue-slice(cs, a, b) = daxue-join(cs.slice(a, b))

/// 夹注里的句读圈。四庫全書本只在夹注里加句读，墨色（不是朱笔圈点）。
#let daxue-mark = guji-judou-mark(kind: "circle", color: black, size: 0.36em)

/// 正文里的全角空格（U+3000）换成不可折叠的 `h(1em)`——typst 会折叠连续空白。
#let daxue-t(s) = {
  let out = ()
  let buf = ""
  for c in s.clusters() {
    if c == "\u{3000}" {
      if buf != "" { out.push(buf); buf = "" }
      out.push(h(1em, weak: false))
    } else {
      buf += c
    }
  }
  if buf != "" { out.push(buf) }
  daxue-join(out)
}

/// 夹注字符串里的 `O` / `○`（源里的句读圈）换成 `guji-judou-mark`，其余照录。
#let daxue-dz(s) = {
  let out = ()
  let buf = ""
  for c in s.clusters() {
    if c == "O" or c == "\u{25CB}" {
      if buf != "" { out.push(buf); buf = "" }
      out.push(daxue-mark)
    } else {
      buf += c
    }
  }
  if buf != "" { out.push(buf) }
  daxue-join(out)
}

/// 夹注：两小列齐头（`guji-jiazhu` 的 `bracket: false`——传统双行夹注不带括号，
/// 四庫全書本也没有）。
#let daxue-jz(s, size: 0.5em) = {
  let cs = s.clusters()
  let n = cs.len()
  if n == 0 {
    []
  } else {
    let h = int(calc.ceil(n / 2))
    guji-jiazhu(
      daxue-dz(daxue-slice(cs, 0, h)),
      daxue-dz(daxue-slice(cs, h, n)),
      size: size,
      bracket: false,
    )
  }
}

/// 跨列续注：本地重做 `guji-jiazhu-xu`。预设版靠 `guji-as-str` 取字符串，
/// 带句读号的 content 会退化成不可断的 `guji-jiazhu`；这里把「填满当前列余白 +
/// 下一列续排」重做一遍，句读圈照样插进去。
#let daxue-jz-xu(s, size: 0.5em) = context {
  let cs = s.clusters()
  let n = cs.len()
  if n == 0 {
    []
  } else {
    let g = guji-geom-now()
    let p = here().position()
    let rest = (g.margin.top + g.h - p.y) / g.size
    let k = int(calc.floor(2 * (rest - 1)))
    if k * 2 >= n {
      daxue-jz(s, size: size)
    } else if k <= 0 {
      (linebreak(), daxue-jz(s, size: size)).join()
    } else {
      let m = n - 2 * k
      let h = int(calc.ceil(m / 2))
      (
        guji-jiazhu(
          daxue-dz(daxue-slice(cs, 0, k)),
          daxue-dz(daxue-slice(cs, k, 2 * k)),
          size: size,
          bracket: false,
        ),
        linebreak(),
        guji-jiazhu(
          daxue-dz(daxue-slice(cs, 2 * k, 2 * k + h)),
          daxue-dz(daxue-slice(cs, 2 * k + h, n)),
          size: size,
          bracket: false,
        ),
      ).join()
    }
  }
}

/// 低格 / 抬頭：平抬（另起一列）+ 挪抬（行内空 n 格）。
/// 源里的缩进是「每列都低 n 格」，这里在缩进变化处另起一列再空格。
#let daxue-ind(n) = {
  if n > 0 {
    (guji-taitou(kind: "line"), guji-taitou(kind: "space", n: n)).join()
  } else {
    []
  }
}

/// 行内空 n 格（不可折叠）。
#let daxue-gap(n) = h(n * 1em, weak: false)

// ── 第 1 页：封面（题签 + 藏书印）──────────────────────────────────────────────
#{
  show: guji-book.with(
    paper: (140mm, 190mm),
    font-size: 18pt,
    chars-per-line: 20,
    lines: 10,
    line-pitch: 1.6,
    font: guji-fonts,
    frame: none,
    banxin: false,
    rules: false,
    punctuation: "none",
    paper-color: white,
  )

  // 题签：封面左上角（中华书局：离天头与前口各约 8–12mm）。
  // 藏书印（白文）：印文取自维基文库页面的版本名「文淵閣四庫全書」，属样张装饰，不是经文。
  // `cols: 3` 是为了绕开 `guji-seal` 的格子溢出（见 daxue-notes.md）：2 列 × 4 行时
  // 最后一行的字会溢出印面，白文印上就变成白字压白纸（看不见）。
  //
  // 卷末那方印也登记在这里：实测 `guji-seal-at` 只有在**第一个** `guji-book` 作用域里
  // 登记才出印（第二个作用域里登记的印，前景的 `guji-seals.get()` 读不到），
  // 所以用 `counter(page).final()` 显式指向最后一页。
  (
    guji-tiqian[大學章句],
    guji-seal-at("文淵閣四庫全書", preset: "cang", cols: 3, x: 18mm, y: 112mm),
    context {
      guji-seal-at("四庫全書", preset: "cang", cols: 2, page: 24, x: 6mm, y: 96mm)
    },
    context {
      guji-seal-at("四庫全書", preset: "cang", cols: 2, page: counter(page).final(), x: 30mm, y: 96mm)
    },
  ).join()
}

// ── 第 2 页起：序 + 大學（四周双边、白口单鱼尾、乌丝栏、每列 20 字、每半叶 10 列）────
#{
  show: guji-book.with(
    paper: (140mm, 190mm),
    font-size: 18pt,
    chars-per-line: 20,
    lines: 10,
    line-pitch: 1.6,
    font: guji-fonts,
    title: [大學章句],
    juan: 1,
    frame: "double",
    banxin: "baikou",
    yuwei: "single",
    jiehang: "wu",
    punctuation: "none",
    paper-color: white,
  )

  daxue-flow((
    // ══ 大學章句序（朱熹序，白文）══
    // 「欽定四庫全書」平抬（另起一列顶格）。
    daxue-t("欽定四庫全書"),
    daxue-ind(1),
    daxue-t("大學章句序"),
    daxue-ind(2),
    daxue-t("大學之書古之大學所以教人之法也蓋自天降"),
    daxue-t("生民則既莫不與之以仁義禮智之性矣然其氣"),
    daxue-t("質之禀或不能齊是以不能皆有以知其性之所"),
    daxue-t("有而全之也一有聰明睿智能盡其性者出於其"),
    daxue-t("閒則天必命之以為億兆之君師使之治而教之"),
    daxue-t("以復其性此伏羲神農黄帝堯舜所以繼天立極"),
    daxue-t("而司徒之職典樂之官所由設也三代之隆其法"),
    daxue-t("寖備然後王宫國都以及閭巷莫不有學人生八"),
    daxue-t("歲則自王公以下至於庻人之子弟皆入小學而"),
    daxue-t("教之以灑掃應對進退之節禮樂射御書數之文"),
    daxue-t("及其十有五年則自天子之元子衆子以至公卿"),
    daxue-t("大夫元士之適子與凡民之俊秀皆入大學而教"),
    daxue-t("之以窮理正心脩巳治人之道此又學校之教大"),
    daxue-t("小之節所以分也夫以學校之設其廣如此教之"),
    daxue-t("之術其次第節目之詳又如此而其所以為教則"),
    daxue-t("又皆本之人君躬行心得之餘不待求之民生日"),
    daxue-t("用彝倫之外是以當世之人無不學其學焉者無"),
    daxue-t("不有以知其性分之所固有職分之所當為而各"),
    daxue-t("俛焉以盡其力此古昔盛時所以治隆於上俗美"),
    daxue-t("於下而非後世之所能及也及周之衰賢聖之君"),
    daxue-t("不作學校之政不脩教化陵夷風俗頽敗時則有"),
    daxue-t("若孔子之聖而不得君師之位以行其政教於是"),
    daxue-t("獨取先王之法誦而傳之以詔後世若曲禮少儀"),
    daxue-t("内則弟子職諸篇固小學之支流餘裔而此篇者"),
    daxue-t("則因小學之成功以著大學之明法外有以極其"),
    daxue-t("規模之大而内有以盡其節目之詳者也三千之"),
    daxue-t("徒蓋莫不聞其説而曾氏之傳獨得其宗於是作"),
    daxue-t("為傳義以𤼵其意及孟子沒而其傳泯焉則其書"),
    daxue-t("雖存而知者鮮矣自是以來俗儒記誦詞章之習"),
    daxue-t("其功倍於小學而無用異端虚無寂滅之教其高"),
    daxue-t("過於大學而無實其他權謀術數一切以就功名"),
    daxue-t("之説與夫百家衆技之流所以惑世誣民充塞仁"),
    daxue-t("義者又紛然雜出乎其閒使其君子不幸而不得"),
    daxue-t("聞大道之要其小人不𦍒而不得䝉至治之澤晦"),
    daxue-t("盲否塞反覆沈痼以及五季之衰而壊亂極矣天"),
    daxue-t("運循環無往不復宋徳隆盛治教休明於是河南"),
    daxue-t("程氏兩夫子出而有以接乎孟氏之傳實始尊信"),
    daxue-t("此篇而表章之既又為之次其簡編𤼵其歸趣然"),
    daxue-t("後古者大學敎人之法聖經賢𫝊之指粲然復明"),
    daxue-t("於世雖以熹之不敏亦幸私淑而與有聞焉顧其"),
    daxue-t("為書猶頗放失是以忘其固陋采而輯之閒亦竊"),
    daxue-t("附巳意補其闕略以俟後之君子極知僭踰無所"),
    daxue-t("逃罪然於國家化民成俗之意學者脩巳治人之"),
    daxue-t("方則未必無小補云淳熈巳酉二月甲子新安朱"),
    daxue-t("熹序"),

    // ══ 大學（經 + 傳十章 + 補傳 + 總論）══
    pagebreak(),
    // 「欽定四庫全書」平抬（另起一列顶格）。
    daxue-t("欽定四庫全書"),
    daxue-ind(1),
    daxue-t("大學"),
    daxue-jz-xu("大舊音泰今讀如字"),
    // 题名行：源里署名前的 10 个全角空格按 20 字列宽改成 7 个（见 daxue-notes.md）
    daxue-gap(7),
    daxue-t("宋　朱子　章句"),
    daxue-ind(2),
    daxue-t("子程子曰大學孔氏之遺書而初學入德之門也"),
    daxue-t("於今可見古人為學次第者獨賴此篇之存而論"),
    daxue-t("孟次之學者必由是而學焉則庻乎其不差矣"),
    daxue-t("大學之道在明明徳在親民在止於至善"),
    daxue-jz-xu("程子曰親當作新O大學者大人之學也明明之也明徳者人之所得乎天而虚靈"),
    daxue-jz-xu("不眛以具衆理而應萬事者也但為氣禀所拘人欲所蔽則有時而昏然其本體之"),
    daxue-jz-xu("明則有未嘗息者故學者當因其所𤼵而遂明之以復其初也新者革其舊之謂也"),
    daxue-jz-xu("言既自明其明徳又當推以及人使之亦有以去其舊染之汚也止者必至於是而"),
    daxue-jz-xu("不遷之意至善則事理當然之極也言明明徳新民皆當止於至善之地而不遷盖"),
    daxue-jz-xu("必其有以盡夫天理之極而無一毫人欲之私也此三者大學之綱領也"),
    daxue-t("知止而后有定定而后能静静而后能安"),
    daxue-t("安而后能慮慮而后能得"),
    daxue-jz-xu("后與後同後放此○止者所當止之地即至善之所在也知之則志有定向静謂心"),
    daxue-jz-xu("不妄動安謂所處而安慮謂處事精詳得謂得其所止"),
    daxue-t("物有本末事"),
    daxue-t("有終始知所先後則近道矣"),
    daxue-jz-xu("明徳為本新民為末知止為始能得為終本始所先末終所後此結上文兩節之意"),
    daxue-t("古之欲明明徳於天下者先治其國欲"),
    daxue-t("治其國者先齊其家欲齊其家者先脩其身欲脩其身"),
    daxue-t("者先正其心欲正其心者先誠其意欲誠其意者先致"),
    daxue-t("其知致知在格物"),
    daxue-jz-xu("治平聲後放此O明明徳於天下者使天下之人皆有以明其明徳也心者身之所"),
    daxue-jz-xu("主也誠實也意者心之所𤼵也實其心之所𤼵欲其必自慊而無自欺也致推極也"),
    daxue-jz-xu("知猶識也推極吾之知識欲其所知無不盡也格至也物猶事也窮至事物之理欲"),
    daxue-jz-xu("其極處無不到也此八者大學之條目也"),
    daxue-t("物格而后知至知至而后意誠意誠而后心正心正而"),
    daxue-t("后身脩身脩而后家齊家齊而后國治國治而后天下"),
    daxue-t("平"),
    daxue-jz-xu("治去聲後放此O物格者物理之極處無不到也知至者吾心之所知無不盡也知"),
    daxue-jz-xu("既盡則意可得而實矣意既實則心可得而正矣脩身以上明明徳之事也齊家以"),
    daxue-jz-xu("下新民之事也物格知至則知所止矣意誠以下則皆得所止之序也"),
    daxue-t("自天子以至於庶人壹是皆以脩身為本"),
    daxue-jz-xu("壹是一切也正心以上皆所以脩身也齊家以下則舉此而錯之耳"),
    daxue-t("其本亂而末治者否"),
    daxue-t("矣其所厚者薄而其所薄者厚未之有也"),
    daxue-jz-xu("本謂身也所厚謂家也此兩節結上文兩節之意"),
    daxue-ind(3),
    daxue-t("右經一章蓋孔子之言而曾子述之"),
    daxue-jz-xu("凡二百五字"),
    daxue-t("其"),
    daxue-t("𫝊十章則曾子之意而門人記之也舊本頗有"),
    daxue-t("錯簡今因程子所定而更考經文别為序次如"),
    daxue-t("左"),
    daxue-jz-xu("凡千五百四十六字O凡𫝊文雜引經𫝊若無統紀然文理接續血脈貫通深淺始"),
    daxue-jz-xu("終至為精密熟讀詳味乆當見之今不盡釋也"),
    daxue-t("康誥曰克明徳"),
    daxue-jz-xu("康誥周書克能也"),
    daxue-t("大甲曰顧諟天之明命"),
    daxue-jz-xu("大讀作泰諟古是字O大甲商書顧謂常目在之也諟猶此也或曰審也天之明命"),
    daxue-jz-xu("即天之所以與我而我之所以為徳者也常目在之則無時不明矣"),
    daxue-t("帝典曰克明峻徳"),
    daxue-jz-xu("峻書作俊O帝典堯典虞書峻大也"),
    daxue-t("皆"),
    daxue-t("自明也"),
    daxue-jz-xu("結所引書皆言自明巳徳之意"),
    daxue-ind(3),
    daxue-t("右傳之首章釋明明徳"),
    daxue-jz-xu("此通下三章至止於信舊本誤在沒世不忘之"),
    daxue-t("下"),
    daxue-t("湯之盤銘曰茍日新日日新又日新"),
    daxue-jz-xu("盤沐浴之盤也銘名其器以自警之辭也茍誠也湯以人之洗濯其心以去惡如沐"),
    daxue-jz-xu("浴其身以去垢故銘其盤言誠能一日有以滌其舊染之汚而自新則當因其已新"),
    daxue-jz-xu("者而日日新之又日新之不可略有閒斷也"),
    daxue-t("康誥曰作新民"),
    daxue-jz-xu("鼓之舞之之謂作言振起其自新之民也"),
    daxue-t("詩曰周雖舊其命維新"),
    daxue-jz-xu("詩大雅文王之篇言周國雖舊至於文王能新其徳以及於民而始受天命也"),
    daxue-t("是故君子無所不用其極"),
    daxue-jz-xu("自新新民皆欲止於至善也"),
    daxue-ind(3),
    daxue-t("右傳之二章釋新民"),
    daxue-t("詩云畿千里惟民所止"),
    daxue-jz-xu("詩商頌𤣥鳥之篇畿王者之都也止居也言物各有所當止之處也"),
    daxue-t("詩云緡蠻黄鳥止于丘隅子曰於止知其所止"),
    daxue-t("可以人而不如鳥乎"),
    daxue-jz-xu("緡詩作緜O詩小雅緡蠻之篇緡蠻鳥聲丘隅岑蔚之處子曰以下孔子説詩之辭"),
    daxue-jz-xu("言人當知所當止之處也"),
    daxue-t("詩云穆穆文王於緝熙敬止為人"),
    daxue-t("君止於仁為人臣止於敬為人子止於孝為人父止於"),
    daxue-t("慈與國人交止於信"),
    daxue-jz-xu("於緝之於音烏O詩文王之篇穆穆深逺之意於歎美辭緝繼續也熙光明也敬止"),
    daxue-jz-xu("言其無不敬而安所止也引此而言聖人之止無非至善五者乃其目之大者也學"),
    daxue-jz-xu("者於此究其精㣲之藴而又推類以盡其餘則於天下之事皆有以知其所止而無"),
    daxue-jz-xu("疑矣"),
    daxue-t("詩云瞻彼淇澳"),
    daxue-t("菉竹猗猗有斐君子如切如磋如琢如磨瑟兮僩兮赫"),
    daxue-t("兮喧兮有斐君子終不可諠兮如切如磋者道學也如"),
    daxue-t("𤥨如磨者自脩也瑟兮僩兮者恂慄也赫兮喧兮者威"),
    daxue-t("儀也有斐君子終不可諠兮者道盛徳至善民之不能"),
    daxue-t("忘也"),
    daxue-jz-xu("澳於六反菉詩作綠猗叶韻音阿僩下版反喧詩作咺諠詩作諼並况晚反恂鄭氏"),
    daxue-jz-xu("讀作峻O詩衛風淇澳之篇淇水名澳隈也猗猗美盛貌興也斐文貌切以刀鋸琢"),
    daxue-jz-xu("以椎鑿皆裁物使成形質也磋以鑢鐋磨以沙石皆治物使其滑澤也治骨角者既"),
    daxue-jz-xu("切而復磋之治玉石者既𤥨而復磨之皆言其治之有緒而益致其精也瑟嚴密之"),
    daxue-jz-xu("貌僩武毅之貌赫喧宣著盛大之貌諠忘也道言也學謂講習討論之事自脩者省"),
    daxue-jz-xu("察克治之功恂慄戰懼也威可畏也儀可象也引詩而釋之以明明明徳者之止於"),
    daxue-jz-xu("至善道學自脩言其所以得之之由恂慄威儀言其徳容表裏之盛卒乃指其實而"),
    daxue-jz-xu("歎美之也"),
    daxue-t("詩云於戲前王不忘君子"),
    daxue-t("賢其賢而親其親小人樂其樂而利其利此以沒世不"),
    daxue-t("忘也"),
    daxue-jz-xu("於戲音嗚呼樂音洛O詩周頌烈文之篇於戲歎辭前王謂文武也君子謂其後賢"),
    daxue-jz-xu("後王小人謂後民也此言前王所以新民者止於至善能使天下後世無一物不得"),
    daxue-jz-xu("其所所以既沒世而人思慕之愈乆而不忘也此兩節咏歎淫泆其味深長當熟玩"),
    daxue-jz-xu("之"),
    daxue-ind(3),
    daxue-t("右傳之三章釋止於至善"),
    daxue-jz-xu("此章内自引淇澳詩以下舊本誤在誠意章下"),
    daxue-t("子曰聽訟吾猶人也必也使無訟乎無情者不得盡其"),
    daxue-t("辭大畏民志此謂知本"),
    daxue-jz-xu("猶人不異於人也情實也引夫子之言而言聖人能使無實之人不敢盡其虚誕之"),
    daxue-jz-xu("辭盖我之明徳既明自然有以畏服民之心志故訟不待聽而自無也觀於此言可"),
    daxue-jz-xu("以知本末之先後矣"),
    daxue-ind(3),
    daxue-t("右傳之四章釋本末"),
    daxue-jz-xu("此章舊本誤在止於信下"),
    daxue-t("此謂知本"),
    daxue-jz-xu("程子曰衍文也"),
    daxue-t("此謂知之至也"),
    daxue-jz-xu("此句之上别有闕文此特其結語耳"),
    daxue-ind(3),
    daxue-t("右傳之五章蓋釋格物致知之義而今亡矣"),
    daxue-jz-xu("此章舊本通下章誤在經文之下"),
    daxue-t("閒嘗竊取程子之意以補之曰"),
    daxue-t("所謂致知在格物者言欲致吾之知在即物而"),
    daxue-t("窮其理也蓋人心之靈莫不有知而天下之物"),
    daxue-t("莫不有理惟於理有未窮故其知有不盡也是"),
    daxue-t("以大學始教必使學者即凡天下之物莫不因"),
    daxue-t("其巳知之理而益窮之以求至乎其極至於用"),
    daxue-t("力之乆而一旦豁然貫通焉則衆物之表裏精"),
    daxue-t("粗無不到而吾心之全體大用無不明矣此謂"),
    daxue-t("物格此謂知之至也"),
    daxue-t("所謂誠其意者毋自欺也如惡惡臭如好好色此之謂"),
    daxue-t("自謙故君子必慎其獨也"),
    daxue-jz-xu("惡好上字皆去聲謙讀為慊苦劫反O誠其意者自脩之首也毋者禁止之辭自欺"),
    daxue-jz-xu("云者知為善以去惡而心之所𤼵有未實也謙快也足也獨者人所不知而已所獨"),
    daxue-jz-xu("知之地也言欲自脩者知為善以去其惡則當實用其力而禁止其自欺使其惡惡"),
    daxue-jz-xu("則如惡惡𦤀好善則如好好色皆務決去而求必得之以自快足於己不可徒茍且"),
    daxue-jz-xu("以徇外而為人也然其實與不實盖有他人所不及知而巳獨知之者故必謹之於"),
    daxue-jz-xu("此以審其㡬焉"),
    daxue-t("小人閒居為不善無所不至見"),
    daxue-t("君子而后厭然揜其不善而著其善人之視已如見其"),
    daxue-t("肺肝然則何益矣此謂誠於中形於外故君子必慎其"),
    daxue-t("獨也"),
    daxue-jz-xu("閒音閑厭鄭氏讀作黶O閒居獨處也厭然消沮閉藏之貌此言小人隂為不善而"),
    daxue-jz-xu("陽欲揜之則是非不知善之當為與惡之當去也但不能實用其力以至此耳然欲"),
    daxue-jz-xu("揜其惡而卒不可揜欲詐為善而卒不可詐則亦何益之有哉此君子所以重以為"),
    daxue-jz-xu("戒而必謹其獨也"),
    daxue-t("曾子曰十目所視十手"),
    daxue-t("所指其嚴乎"),
    daxue-jz-xu("引此以明上文之意言雖幽獨之中而其善惡之不可揜如此可畏之甚也"),
    daxue-t("富"),
    daxue-t("潤屋徳潤身心廣體胖故君子必誠其意"),
    daxue-jz-xu("胖步丹反O胖安舒也言富則能潤屋矣徳則能潤身矣故心無愧怍則廣大寛平"),
    daxue-jz-xu("而體常舒泰徳之潤身者然也盖善之實於中而形於外者如此故又言此以結之"),
    daxue-ind(3),
    daxue-t("右傳之六章釋誠意"),
    daxue-jz-xu("經曰欲誠其意先致其知又曰知至而后意誠盖心體之明有所未盡則其所𤼵必"),
    daxue-jz-xu("有不能實用其力而茍焉以自欺者然或已明而不謹乎此則其所明又非巳有而"),
    daxue-jz-xu("無以為進徳之基故此章之指必承上章而通考之然後有以見其用力之始終其"),
    daxue-jz-xu("序不可亂而功不可闕如此云"),
    daxue-t("所謂脩身在正其心者身有所忿懥則不得其正有所"),
    daxue-t("恐懼則不得其正有所好樂則不得其正有所憂患則"),
    daxue-t("不得其正"),
    daxue-jz-xu("程子曰身有之身當作心忿弗粉反懥敕值反好樂並去聲O忿懥怒也盖是四者"),
    daxue-jz-xu("皆心之用而人所不能無者然一有之而不能察則欲動情勝而其用之所行或不"),
    daxue-jz-xu("能不失其正矣"),
    daxue-t("心不在"),
    daxue-t("焉視而不見聽而不聞食而不知其味"),
    daxue-jz-xu("心有不存則無以檢其身是以君子必察乎此而敬以直之然後此心常存而身無"),
    daxue-jz-xu("不脩也"),
    daxue-t("此謂脩身在正其心"),
    daxue-ind(3),
    daxue-t("右傳之七章釋正心脩身"),
    daxue-jz-xu("此亦承上章以起下章盖意誠則眞無惡而實有善矣所以能存是心以檢其身然"),
    daxue-jz-xu("或但知誠意而不能密察此心之存否則又無以直内而脩身也O自此以下並以"),
    daxue-jz-xu("舊文為正"),
    daxue-t("所謂齊其家在脩其身者人之其所親愛而辟焉之其"),
    daxue-t("所賤惡而辟焉之其所畏敬而辟焉之其所哀矜而辟"),
    daxue-t("焉之其所敖惰而辟焉故好而知其惡惡而知其羙者"),
    daxue-t("天下鮮矣"),
    daxue-jz-xu("辟讀為僻惡而之惡敖好並去聲鮮上聲O人謂衆人之猶於也辟猶偏也五者在"),
    daxue-jz-xu("人本有當然之則然常人之情惟其所向而不加察焉則必陷於一偏而身不脩矣"),
    daxue-t("故諺有之曰人"),
    daxue-t("莫知其子之惡莫知其苗之碩"),
    daxue-jz-xu("諺音彦碩叶韻時若反O諺俗語也溺愛者不明貪得者無厭是則偏之為害而家"),
    daxue-jz-xu("之所以不齊也"),
    daxue-t("此謂身不脩不可以齊其家"),
    daxue-ind(3),
    daxue-t("右傳之八章釋脩身齊家"),
    daxue-t("所謂治國必先齊其家者其家不可敎而能敎人者無"),
    daxue-t("之故君子不出家而成敎於國孝者所以事君也弟者"),
    daxue-t("所以事長也慈者所以使衆也"),
    daxue-jz-xu("弟去聲長上聲O身脩則家可敎矣孝弟慈所以脩身而敎於家者也然而國之所"),
    daxue-jz-xu("以事君事長使衆之道不外乎此此所以家齊於上而敎成於下也"),
    daxue-t("康"),
    daxue-t("誥曰如保赤子心誠求之雖不中不逺矣未有學養子"),
    daxue-t("而后嫁者也"),
    daxue-jz-xu("中去聲O此引書而釋之又明立敎之本不假强為在識其端而推廣之耳"),
    daxue-t("一"),
    daxue-t("家仁一國興仁一家讓一國興讓一人貪戾一國作亂"),
    daxue-t("其機如此此謂一言僨事一人定國"),
    daxue-jz-xu("僨音奮O一人謂君也機𤼵動所由也僨覆敗也此言敎成於國之效"),
    daxue-t("堯舜帥天下以仁而民從之桀紂帥"),
    daxue-t("天下以暴而民從之其所令反其所好而民不從是故"),
    daxue-t("君子有諸巳而后求諸人無諸巳而后非諸人所藏乎"),
    daxue-t("身不恕而能喻諸人者未之有也"),
    daxue-jz-xu("好去聲O此又承上文一人定國而言有善於巳然後可以責人之善無惡於已然"),
    daxue-jz-xu("後可以正人之惡皆推已以及人所謂恕也不如是則所令反其所好而民不從矣"),
    daxue-jz-xu("喻曉也"),
    daxue-t("故治國在齊其家"),
    daxue-jz-xu("通結上文"),
    daxue-t("詩云桃之夭夭其"),
    daxue-t("葉蓁蓁之子于歸宜其家人宜其家人而后可以敎國"),
    daxue-t("人"),
    daxue-jz-xu("夭平聲蓁音臻O詩周南桃夭之篇夭夭少好貌蓁蓁羙盛貌興也之子猶言是子"),
    daxue-jz-xu("此指女子之嫁者而言也婦人謂嫁曰歸宜猶善也"),
    daxue-t("詩云宜兄宜弟宜兄宜弟而后可以敎"),
    daxue-t("國人"),
    daxue-jz-xu("詩小雅蓼蕭篇"),
    daxue-t("詩云其儀不忒正是四國其為父子兄弟"),
    daxue-t("足法而后民法之也"),
    daxue-jz-xu("詩曹風鳲鳩篇忒差也"),
    daxue-t("此謂治國在齊其家"),
    daxue-jz-xu("此三引詩皆以咏嘆上文之事而又結之如此其味深長最宜潛玩"),
    daxue-ind(3),
    daxue-t("右傳之九章釋齊家治國"),
    daxue-t("所謂平天下在治其國者上老老而民興孝上長長而"),
    daxue-t("民興弟上恤孤而民不倍是以君子有絜矩之道也"),
    daxue-jz-xu("長上聲弟去聲倍與背同絜胡結反O老老所謂老吾老也興謂有所感𤼵而興起"),
    daxue-jz-xu("也孤者幼而無父之稱絜度也矩所以為方也言此三者上行下效捷於影響所謂"),
    daxue-jz-xu("家齊而國治也亦可以見人心之所同而不可使有一夫之不獲矣是以君子必當"),
    daxue-jz-xu("因其所同推以度物使彼我之閒各得分願則上下四旁均齊方正而天下平矣"),
    daxue-t("所惡於上毋以使下所惡於下毋以事上所惡於前毋"),
    daxue-t("以先後所惡於後毋以從前所惡於右毋以交於左所"),
    daxue-t("惡於左毋以交於右此之謂絜矩之道"),
    daxue-jz-xu("惡先並去聲O此覆解上文絜矩二字之義如不欲上之無禮於我則心以此度下"),
    daxue-jz-xu("之心而亦不敢以此無禮使之不欲下之不忠於我則必以此度上之心而亦不敢"),
    daxue-jz-xu("以此不忠事之至於前後左右無不皆然則身之所處上下四旁長短廣狹彼此如"),
    daxue-jz-xu("一而無不方矣彼同有是心而興起焉者又豈有一夫之不獲哉所操者約而所及"),
    daxue-jz-xu("者廣此平天下之要道也故章内之意皆自此而推之"),
    daxue-t("詩云樂只君子民之父母民之所好好"),
    daxue-t("之民之所惡惡之此之謂民之父母"),
    daxue-jz-xu("樂音洛只音紙好惡並去聲下並同O詩小雅南山有臺之篇只語助辭言能絜矩"),
    daxue-jz-xu("而以民心為巳心則是愛民如子而民愛之知父母矣"),
    daxue-t("詩"),
    daxue-t("云節彼南山維石巖巖赫赫師尹民具爾瞻有國者不"),
    daxue-t("可以不慎辟則為天下僇矣"),
    daxue-jz-xu("節讀為截辟讀為僻僇與戮同O詩小雅節南山之篇節截然高大貌師尹周大師"),
    daxue-jz-xu("尹氏也具俱也辟偏也言在上者人所瞻仰不可不謹若不能絜矩而好惡徇於一"),
    daxue-jz-xu("巳之偏則身弑國亡為天下之大戮矣"),
    daxue-t("詩云殷之未喪師克配上帝儀"),
    daxue-t("監于殷峻命不易道得衆則得國失衆則失國"),
    daxue-jz-xu("喪去聲儀詩作宜峻詩作駿易去聲O詩文王篇師衆也配對也配上帝言其為天"),
    daxue-jz-xu("下君而對乎上帝也監視也峻大也不易言難保也道言也引詩而言此以結上文"),
    daxue-jz-xu("兩節之意有天下者能存此心而不失則所以絜矩而與民同欲者自不能巳矣"),
    daxue-t("是故君子先慎乎徳有徳此有人有人此有土"),
    daxue-t("有土此有財有財此有用"),
    daxue-jz-xu("先慎乎徳承上文不可不謹而言徳即所謂明徳有人謂得衆有土謂得國有國則"),
    daxue-jz-xu("不患無財用矣"),
    daxue-t("徳者本也財者末也"),
    daxue-jz-xu("本上文而言"),
    daxue-t("外本"),
    daxue-t("内末爭民施奪"),
    daxue-jz-xu("人君以徳為外以財為内則是爭鬭其民而施之以劫奪之敎也盖財者人之所同"),
    daxue-jz-xu("欲不能絜矩而欲専之則民亦起而争奪矣"),
    daxue-t("是故財聚則民散財散則民"),
    daxue-t("聚"),
    daxue-jz-xu("外本内末故財聚爭民施奪故民散反是則有徳而有人矣"),
    daxue-t("是故言悖而出者亦"),
    daxue-t("悖而入貨悖而入者亦悖而出"),
    daxue-jz-xu("悖布内反O悖逆也此以言之出入明貨之出入也自先慎乎徳以下至此又因財"),
    daxue-jz-xu("貨以明能絜矩與不能者之得失也"),
    daxue-t("康誥曰惟命不于"),
    daxue-t("常道善則得之不善則失之矣"),
    daxue-jz-xu("道言也因上文引文王詩之意而申言之其丁寧反覆之意益深切矣"),
    daxue-t("楚書曰楚國無以為寳惟善以為寳"),
    daxue-jz-xu("楚書楚語言不寳金玉而寳善人也"),
    daxue-t("舅犯曰亡人無以為寳仁親以為寳"),
    daxue-jz-xu("舅犯晉文公舅狐偃字子犯亡人文公時為公子出亡在外也仁愛也事見檀弓此"),
    daxue-jz-xu("兩節又明不外本而内末之意"),
    daxue-t("秦"),
    daxue-t("誓曰若有一个臣斷斷兮無他技其心休休焉其如有"),
    daxue-t("容焉人之有技若巳有之人之彦聖其心好之不啻若"),
    daxue-t("自其口出寔能容之以能保我子孫黎民尚亦有利哉"),
    daxue-t("人之有技媢疾以惡之人之彦聖而違之俾不通寔不"),
    daxue-t("能容以不能保我子孫黎民亦曰殆哉"),
    daxue-jz-xu("个古賀反書作介斷丁亂反媢音冒O秦誓周書斷斷誠一之貌彦美士也聖通明"),
    daxue-jz-xu("也尚庶㡬也媢忌也違拂戾也殆危也"),
    daxue-t("唯仁人"),
    daxue-t("放流之迸諸四夷不與同中國此謂唯仁人為能愛人"),
    daxue-t("能惡人"),
    daxue-jz-xu("迸讀為屏古字通用O迸猶遂也言有此媢疾之人妨賢而病國則仁人必深惡而"),
    daxue-jz-xu("痛絶之以其至公無私故能得好惡之正如此也"),
    daxue-t("見賢而不能舉舉而不能先命也"),
    daxue-t("見不善而不能退退而不能逺過也"),
    daxue-jz-xu("命鄭氏云當作幔程子云當作怠未詳孰是逺去聲O若此者知所愛惡矣而未能"),
    daxue-jz-xu("盡愛惡之道盖君子而未仁者也"),
    daxue-t("好人之所惡"),
    daxue-t("惡人之所好是謂拂人之性菑必逮夫身"),
    daxue-jz-xu("菑古灾字夫音扶O拂逆也好善而惡惡人之性也至於拂人之性則不仁之甚者"),
    daxue-jz-xu("也自秦誓至此又皆以申言好惡公私之極以明上文所引南山有臺節南山之意"),
    daxue-t("是故君子有大道必忠信以得之驕泰"),
    daxue-t("以失之"),
    daxue-jz-xu("君子以位言之道謂居其位而脩巳治人之術𤼵已自盡為忠循物無違謂信驕者"),
    daxue-jz-xu("矜高泰者侈肆此因上所引文王康誥之意而言章内三言得失而語益加切盖至"),
    daxue-jz-xu("此而天理存亡之㡬決矣"),
    daxue-t("生財"),
    daxue-t("有大道生之者衆食之者寡為之者疾用之者舒則財"),
    daxue-t("恒足矣"),
    daxue-jz-xu("恒胡登反O吕氏曰國無遊民則生者衆矣朝無幸位則食者寡矣不奪農時則為"),
    daxue-jz-xu("之疾矣量入為出則用之舒矣愚按此因有土有財而言以明足國之道在乎務本"),
    daxue-jz-xu("而節用非必外本内末而後財可聚也自此以至終篇皆一意也"),
    daxue-t("仁者以財𤼵身不仁者以身𤼵財"),
    daxue-jz-xu("𤼵猶起也仁者散財以得民不仁者亡身以殖貨"),
    daxue-t("未有上好仁而下不好義者也未"),
    daxue-t("有好義其事不終者也未有府庫財非其財者也"),
    daxue-jz-xu("上好仁以愛其下則下好義以忠其上所以事必有終而府庫之財無悖出之患也"),
    daxue-t("孟獻子曰畜馬乘"),
    daxue-t("不察於雞豚伐冰之家不畜牛羊百乘之家不畜聚斂"),
    daxue-t("之臣與其有聚斂之臣寧有盜臣此謂國不以利為利"),
    daxue-t("以義為利也"),
    daxue-jz-xu("畜許六反乘斂並去聲O孟獻子魯之賢大夫仲孫蔑也畜馬乘士初試為大夫者"),
    daxue-jz-xu("也伐冰之家卿大夫以上喪祭用冰者也百乘之家有采地者也君子寧亡巳之財"),
    daxue-jz-xu("而不忍傷民之力故寧有盜臣而不畜聚斂之臣此謂以下釋獻子之言也"),
    daxue-t("長國家而務財用者必自小"),
    daxue-t("人矣彼為善之小人之使為國家菑害並至雖有善者"),
    daxue-t("亦無如之何矣此謂國不以利為利以義為利也"),
    daxue-jz-xu("長上聲彼為善之此句上下疑有闕文誤字O自由也言由小人導之也此一節深"),
    daxue-jz-xu("明以利為利之害而重言以結之其丁寧之意切矣"),
    daxue-ind(3),
    daxue-t("右傳之十章釋治國平天下"),
    daxue-jz-xu("此章之義務在與民同好惡而不専其利皆推廣絜矩之意也能如是則親賢樂利"),
    daxue-jz-xu("各得其所而天下平矣"),
    daxue-t("凡傳十章"),
    daxue-t("前四章統論綱領指趣後六章細論條目工夫"),
    daxue-t("其第五章乃明善之要第六章乃誠身之本在"),
    daxue-t("初學尤為當務之急讀者不可以其近而忽之"),
    daxue-t("也"),
    daxue-ind(1),
    daxue-t("大學"),

    // ══ 卷末：牌记（样张装饰；文字取自识典古籍 SK0540《提要》，不是经文）══
    // 卷末的藏书印登记在**第一个** guji-book 作用域里（见上面注释）。
    linebreak(),
    guji-paiji("欽定四庫全書經部八四書章句集註四書類", cols: 2, size: 0.7em, double: true)
  ))
}

// ── 版式参数（便于核对）────────────────────────────────────────────────────────
// paper (140mm, 190mm) / font-size 18pt / chars-per-line 20 / lines 10 / line-pitch 1.6
// frame "double"（四周双边）/ banxin "baikou"（白口）/ yuwei "single"（单鱼尾）
// jiehang "wu"（乌丝栏）/ punctuation "none"（白文；句读只在夹注里用 guji-judou-mark）
// title 大學章句 / juan 1（卷一）/ page-numbering "一"（汉字数字）
// 夹注 size 0.5em、bracket false；每块最多 2×16 字 = 16 行 = 8 格



