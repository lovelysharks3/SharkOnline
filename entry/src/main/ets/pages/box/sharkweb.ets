import { webview } from '@kit.ArkWeb'

@Entry
@Component
struct 智慧教务{
  build() {
    Column() {
      Web({ src: 'https://lovelysharks3.github.io/sharkweb/', controller: new webview.WebviewController() })
        .javaScriptAccess(true).domStorageAccess(true)
    }.height('100%').width('100%')
  }
}