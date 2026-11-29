///|
let host_name : String = "org.wantjoy.gallery_dl"

///|
priv struct MenuItem {
  id : String
  title : String
  context : String
}

///|
let menu_items : Array[MenuItem] = [
  {
    id: "gallery-dl-page",
    title: "gallery-dl: このページ",
    context: "page",
  },
  {
    id: "gallery-dl-link",
    title: "gallery-dl: このリンク",
    context: "link",
  },
  {
    id: "gallery-dl-selection",
    title: "gallery-dl: 選択中のURL",
    context: "selection",
  },
]

///|
priv enum HostMessage {
  Started
  Done
  Failed(code~ : Int32?, error~ : String?)
}

///|
priv struct NotificationBody {
  title : String
  message : String
}

///|
fn non_empty(s : String) -> String? {
  if s.length() > 0 {
    Some(s)
  } else {
    None
  }
}

///|
fn pick_url(
  menu_item_id : String,
  page_url? : String,
  link_url? : String,
  selection_text? : String,
) -> String? {
  match menu_item_id {
    "gallery-dl-page" => page_url
    "gallery-dl-link" => link_url
    "gallery-dl-selection" =>
      selection_text.bind(fn(text) { non_empty(text.trim().to_owned()) })
    _ => None
  }
}

///|
fn parse_host_message(
  status : String,
  has_code : Bool,
  code : Int32,
  error : String,
) -> HostMessage? {
  match status {
    "started" => Some(Started)
    "done" => Some(Done)
    "failed" =>
      Some(
        Failed(
          code=if has_code { Some(code) } else { None },
          error=non_empty(error),
        ),
      )
    _ => None
  }
}

///|
fn format_notification(url : String, msg : HostMessage) -> NotificationBody {
  match msg {
    Started => { title: "gallery-dl 開始", message: url, }
    Done => { title: "gallery-dl 完了", message: url, }
    Failed(code~, error~) => {
      let code_str = match code {
        Some(c) => c.to_string()
        None => "?"
      }
      let err_suffix = match error {
        Some(e) if e.length() > 0 => ": \{e}"
        _ => ""
      }
      {
        title: "gallery-dl 失敗",
        message: "\{url}\n(exit \{code_str}\{err_suffix})",
      }
    }
  }
}

///|
#external
priv type JsPort

///|
extern "js" fn has_browser() -> Bool =
  #|() => typeof browser !== "undefined"

///|
extern "js" fn on_installed(cb : () -> Unit) -> Unit =
  #|(cb) => { browser.runtime.onInstalled.addListener(() => cb()); }

///|
extern "js" fn remove_all_menus_then(cb : () -> Unit) -> Unit =
  #|(cb) => { browser.contextMenus.removeAll().then(() => cb()); }

///|
extern "js" fn create_menu_item(
  id : String,
  title : String,
  context : String,
) -> Unit =
  #|(id, title, context) => { browser.contextMenus.create({ id, title, contexts: [context] }); }

///|
extern "js" fn on_menu_clicked(
  cb : (String, String, String, String) -> Unit,
) -> Unit =
  #|(cb) => {
  #|  browser.contextMenus.onClicked.addListener((info) =>
  #|    cb(
  #|      String(info.menuItemId ?? ""),
  #|      typeof info.pageUrl === "string" ? info.pageUrl : "",
  #|      typeof info.linkUrl === "string" ? info.linkUrl : "",
  #|      typeof info.selectionText === "string" ? info.selectionText : "",
  #|    ),
  #|  );
  #|}

///|
extern "js" fn notify(title : String, message : String) -> Unit =
  #|(title, message) => { browser.notifications.create({ type: "basic", title, message }); }

///|
extern "js" fn connect_native(host : String) -> JsPort =
  #|(host) => browser.runtime.connectNative(host)

///|
extern "js" fn port_on_message(
  port : JsPort,
  cb : (String, Bool, Int32, String) -> Unit,
) -> Unit =
  #|(port, cb) => {
  #|  port.onMessage.addListener((m) =>
  #|    cb(
  #|      String(m?.status ?? ""),
  #|      typeof m?.code === "number",
  #|      typeof m?.code === "number" ? m.code | 0 : 0,
  #|      typeof m?.error === "string" ? m.error : "",
  #|    ),
  #|  );
  #|}

///|
extern "js" fn port_on_disconnect(port : JsPort, cb : (String) -> Unit) -> Unit =
  #|(port, cb) => {
  #|  port.onDisconnect.addListener((p) => {
  #|    if (p.error) cb(String(p.error.message ?? ""));
  #|  });
  #|}

///|
extern "js" fn port_post_url(port : JsPort, url : String) -> Unit =
  #|(port, url) => { port.postMessage({ url }); }

///|
extern "js" fn port_disconnect(port : JsPort) -> Unit =
  #|(port) => { port.disconnect(); }

///|
fn run_gallery_dl(url : String) -> Unit {
  let port = connect_native(host_name)
  port_on_message(port, fn(status, has_code, code, error) {
    match parse_host_message(status, has_code, code, error) {
      Some(msg) => {
        let body = format_notification(url, msg)
        notify(body.title, body.message)
        if !(msg is Started) {
          port_disconnect(port)
        }
      }
      None => ()
    }
  })
  port_on_disconnect(port, fn(err_msg) {
    notify("gallery-dl エラー", "\{url}\n\{err_msg}")
  })
  port_post_url(port, url)
}

///|
fn main {
  if has_browser() {
    on_installed(fn() {
      remove_all_menus_then(fn() {
        for item in menu_items {
          create_menu_item(item.id, item.title, item.context)
        }
      })
    })
    on_menu_clicked(fn(menu_item_id, page_url, link_url, selection_text) {
      match
        pick_url(
          menu_item_id,
          page_url?=non_empty(page_url),
          link_url?=non_empty(link_url),
          selection_text?=non_empty(selection_text),
        ) {
        Some(url) => run_gallery_dl(url)
        None => ()
      }
    })
  }
}
