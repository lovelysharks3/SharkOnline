import { webview } from '@kit.ArkWeb'

@Entry
@Component
struct 智慧教务{
  build() {
    Column() {
      Web({ src: 'https://m.fjpit.com/', controller: new webview.WebviewController() })
        .javaScriptAccess(true).domStorageAccess(true)
    }.height('100%').width('100%')
  }
}