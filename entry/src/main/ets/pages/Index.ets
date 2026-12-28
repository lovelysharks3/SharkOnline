import { window , KeyboardAvoidMode } from '@kit.ArkUI'
import * as 智慧教务 from './智慧教务'
import { preferences } from '@kit.ArkData'
import { 主题 } from './color'

let color=主题.浅色

//region #类型声明
interface 文章_类型{
  标题?:string
  内容?:string
  隐藏?:boolean
  类型?:string
}
interface 日程提醒_类型 {
  内容: string
  日期: number
  完成: boolean
}
@ObservedV2 class 日程提醒_类{
  @Trace 内容:string
  @Trace 日期:number
  @Trace 完成:boolean
  constructor(内容:string,日期:number,完成:boolean=false) {
    this.内容 = 内容
    this.日期 = 日期
    this.完成 = 完成
  }
}
interface 百宝箱_类型{
  文本:string
  图标:Resource
  路径:string
}
//endregion
//region #顶栏弹窗
@Extend(Row) function 顶栏(){
  .backgroundColor(color.卡片颜色)
  .height(36)
  .borderRadius(100)
  .padding(4)
}
@Styles function 缓入动画(){
  .transition(
    TransitionEffect.OPACITY
      .combine(TransitionEffect.scale({x:0.8,y:0.8,z:1}))
      .animation({
        duration: 150,
        curve: Curve.EaseOut
      })
  )
}
@Extend(Button) function 顶栏按钮(){
  .constraintSize({minWidth:72})
  .height('100%')
  .fontSize(15)
  .margin(3)
  .padding(3)
}
@Extend(Button) function 按钮(){
  .backgroundColor(color.表头颜色)
  .fontColor(color.文字颜色)
  .shadow({radius:8,color:'rgba(0,0,0,0.1)'})
  .clickEffect({level:ClickEffectLevel.LIGHT,scale:0.8})
}
@Extend(TextInput) function 输入框(){
  .backgroundColor(color.表头颜色)
  .borderRadius(8)
  .fontColor(color.文字颜色)
  .placeholderColor(Color.Gray)
}
@Extend(Row) function 设置选项(){
  .width('100%')
  .height(32)
  .justifyContent(FlexAlign.SpaceBetween)
  .margin(8)
}
@Extend(Toggle) function 选项开关(){
  .aspectRatio(2)
  .height('100%')
  .padding(2)
}
//endregion
//region #其他css
@Styles function 卡片(){
  .constraintSize({minHeight:150})
  .width(256)
  .padding(16)
  .borderRadius(16)
  .backgroundColor(color.卡片颜色)
  .shadow({radius:8,color:'rgba(0,0,0,0.1)'})
}
@Styles function 文章(){
  .margin({top:6,bottom:6})
  .width('calc(100% - 16vp)')
  .transition(
    TransitionEffect.SLIDE
      .animation({
        duration: 300,
        curve: Curve.EaseOut,
    })
  )
}
@Extend(Text) function h1(){
  .fontColor(color.文字颜色)
  .fontSize(20)
  .fontWeight(750)
  // .width('100%')
}
@Extend(Text) function h2(){
  .fontColor(color.小字颜色)
  .fontSize(15)
  .width('100%')
}
//endregion

@Entry
@Component
struct Index {
  // region #变量声明
  @State 键盘避让:number = 0
  滚动条:Scroller=new Scroller()
  课表功能:智慧教务.内部功能 = new 智慧教务.内部功能()
  // 通知权限 = this.getUIContext().getHostContext() as common.UIAbilityContext

  日程提醒缓存:preferences.Preferences=preferences.getPreferencesSync(this.getUIContext().getHostContext(),{name:'notebook'})
  用户信息缓存:preferences.Preferences=preferences.getPreferencesSync(this.getUIContext().getHostContext(),{name:'user'})
  设置缓存:preferences.Preferences=preferences.getPreferencesSync(this.getUIContext().getHostContext(),{name:'setting'})
  @State 设置:Record<string,string>[]=this.设置缓存.getAllSync() as Record<string,string>[]
  @State 弹窗:string=''
  @State 用户名:string=this.用户信息缓存.getSync('学号','') as string ; @State 密码:string=''
  @StorageLink('姓名') 姓名:string='登录'
  @State 备忘录:string=`课表指南：\n\n登录以获取课表，右上角小圆点刷新\n点击具体课程显示课程信息\n点击表头日期可在当日设置提醒\n课表上的<当日日期>会有绿色标记\n\n<午休>栏会显示当前课程的信息\n\n加载课表时，优先加载<本地课表>\n同时请求新的课表并存入<本地课表>\n\n
       设计理念：希望通过最少的时间与最少的点击获取<需要的信息>，并通过最直观的方式展示
       因此整个软件会尽量将所有高频信息放在最容易看到的地方，<下一节课的课程信息><今天是周几，对应的课是哪些><要做的事情>都可以在打开页面时快速获取，不需要反复切换页面与点击
       添加新功能不应该使原本直观的信息变得难以获取，不应该增加操作成本，功能应按使用率和重要程度划分，不重要的功能应当放入多级菜单，减少主页的不必要信息
       追求更快的加载速度，课表请求完成后存入本地，下次启动时先加载本地课表，同时请求并更新在线课表，实现无感加载
       `//因为周日时可能要看下周一的课，因此请求的课表为当前周时，会同时请求下一周的课表，请求下一周的课表时，会请求上一周的课表确认前面没课以实现当前课程信息准确，请求其他周时则仅正常请求当周课表`
  @StorageLink('控制台') 控制台变量:string= ''
  @State 文章渐显计数:number = 0
  文章列表:文章_类型[] = [
    {标题:'    啊😲？云朵☁️😄，哒↘哒↗哒↘哒↗哒↘，好想玩原神😨，云☁️原神😙，当当当当当😊，看精彩纷纷👍🎊😆，云☁️原神😄，呜呜呜呜呜，好想玩原神😭😭😭云☁️原神，朋友已就位😊😃😆，一起玩原神，云☁️原神！啊啊啊啊啊😙，好想玩原神😙云☁️原神，哈哈哈哈哈🤣🤣🤣，一起玩原神，云☁️原神，好好好想，🤩想玩玩原神😋网页云端，低功耗不失真😌， WiFi网线🥰，都可以60帧😍，来来来来👏，进入云☁️原神    ',类型:'轮播图'},
    {标题:'日志',类型:'控制台',隐藏:this.设置['开发者模式']?false:true},
    {标题:'日志',类型:'课表'},
    {标题:'备忘录',内容:'右上角小圆点刷新\n别忘了校园跑和网课，记得倒垃圾\n上午 7:00晨跑  7:10晨检  12:00午休\n下午 7:00晚自习  9:30晚点  10:30熄灯',类型:'文本'},
  ]
  百宝箱列表:百宝箱_类型[] = [
    {文本:'智慧教务',路径:'zhjw',图标:$rawfile('box/zhjw.jpg')},
    {文本:'鲨鱼网站',路径:'sharkweb',图标:$rawfile('box/shark_png.png')},
  ]
  // endregion
  // region #自定义组件
  @Builder
  loginbutton(文本:string){
    Button(文本).按钮().borderRadius(6)
      .onClick(() => {
        this.弹窗=''
        if(this.用户名==='clear'){this.设置缓存.clearSync();this.设置缓存.flush()}
        if(!this.用户名||!this.密码)return
        this.课表功能.登录(this.用户名,this.密码)
      })
  }
  @Builder
  设置选项(文本:string,功能:string,描述:string=''){
    Row(){
      Row(){
        Text(文本+' ').h1()
        if(描述){Image($rawfile('svg/提示.svg')).height(20).aspectRatio(1).colorFilter(color.文字颜色)}
      }.onClick(()=>{描述&&this.弹窗提示(描述)})
      // Text(){
      //   Span(文本+' ')
      //   if(描述){ImageSpan($rawfile('svg/提示.svg')).height(20).aspectRatio(1).verticalAlign(ImageSpanAlignment.CENTER).colorFilter(color.文字颜色)}
      // }.h1().onClick(()=>{描述&&this.弹窗提示(描述)})
      Toggle({type:ToggleType.Switch,isOn:this.设置[功能]}).选项开关()
        .onChange((i:boolean)=>{
          // if(功能==='课程通知'&&i){
          //   notificationManager.requestEnableNotification(this.通知权限,(e:Error)=>{
          //     if(e){
          //       this.弹窗提示('通知打开失败')
          //       setTimeout(()=>{
          //         this.缓存变量.设置[功能]=false
          //         this.缓存.putSync('设置',JSON.stringify(this.缓存变量.设置))
          //         this.缓存.flush()
          //         this.缓存变量={设置:this.缓存变量.设置}
          //       },200)
          //     }
          //     else{
          //       this.弹窗提示('通知打开成功')
          //     }
          //   })
          // }

          if(功能==='开发者模式'){
            // this.文章渐显计数=0
            this.文章列表[1].隐藏=!this.文章列表[1].隐藏
            this.文章渐显()
          }
          this.设置[功能]=i
          this.设置缓存.putSync(功能,this.设置[功能])
          this.设置缓存.flush()
        })
    }.设置选项()
  }
  // endregion
  // region #函数
  弹窗提示(内容:string,时间:number=2500){
    this.getUIContext().getPromptAction().showToast({
      message: 内容,
      duration: 时间,
      bottom: 60,
      backgroundColor: color.表格颜色,
      backgroundBlurStyle: BlurStyle.NONE,
      textColor: color.文字颜色,
      shadow:color.阴影,
    })
  }
  文章渐显(计数:number=0){
    this.文章渐显计数=0
    this.文章列表.forEach((i:文章_类型,_n) => {
      setTimeout(()=>{
        this.文章渐显计数++
      },计数*80+80)
      if(!i.隐藏){计数++}
    })
  }
  // endregion
  // region #日程提醒
  @State 日程提醒输入:string = ''
  日程提醒选择:日程提醒_类|null = null
  @State @Watch('日程提醒存储') 日程提醒列表:日程提醒_类[] = this.日程提醒重构()
  日程提醒存储(){
    let 列表i:日程提醒_类型[] = this.日程提醒列表.map(it => ({
      内容: it.内容, 日期: it.日期, 完成: it.完成
    }) as 日程提醒_类型)
    this.日程提醒缓存.putSync('日程提醒',列表i)
    this.日程提醒缓存.flush()
  }
  日程提醒重构(){
    let 列表i = this.日程提醒缓存.getSync('日程提醒',[new 日程提醒_类('测试文本',0)]) as 日程提醒_类型[]
    return 列表i.map(i => new 日程提醒_类(i.内容, i.日期, i.完成) )
  }
  具体日期显示(时间戳:number){
    let 时间 = new Date(时间戳)
    let 星期 = '',相隔天数 = '',相隔时间 = Date.now()-时间戳
    switch (时间.getDay()){
      case 0:星期='周日';break
      case 1:星期='周一';break
      case 2:星期='周二';break
      case 3:星期='周三';break
      case 4:星期='周四';break
      case 5:星期='周五';break
      case 6:星期='周六';break
    }
    if(相隔时间>=0&&相隔时间<1000*60*60*24){相隔天数='今天'}
    else if(相隔时间>=1000*60*60*24&&相隔时间<1000*60*60*24*2){相隔天数='昨天'}
    else if(相隔时间>=-1000*60*60*24&&相隔时间<0){相隔天数='明天'}
    else if(相隔时间>0){相隔天数=Math.floor(Math.abs(相隔时间)/(1000*60*60*24))+'天前'}
    else if(相隔时间<0){相隔天数=Math.floor(Math.abs(相隔时间)/(1000*60*60*24))+1+'天后'}
    return `${时间.getFullYear()}-${时间.getMonth()+1}-${时间.getDate()} ${星期} ${相隔天数}`
  }
  @Builder
  日程提醒页面(){
    Column(){
      // TextClock().fontSize(12).fontColor(color.小字颜色)
      if(this.日程提醒列表[0]){
        List(){
          ListItem(){}.height(42)
          ForEach(this.日程提醒列表,(i:日程提醒_类,n:number)=>{

              ListItem(){
                Row(){
                  Text(){
                    Span(i.内容).fontSize(12).fontColor(color.文字颜色)
                    if(i.日期){Span('\n'+this.具体日期显示(i.日期)).fontSize(10).fontColor(color.小字颜色)}
                    else{Span('\n全局日程提醒').fontSize(10).fontColor(color.小字颜色)}
                  }.layoutWeight(1)
                  Blank().width(8)
                  Button(this.日程提醒列表[n].完成?'删除':'完成')
                    .borderRadius(8)
                    .fontSize(12)
                    .backgroundColor(this.日程提醒列表[n].完成?color.红:color.蓝).fontColor(color.文字颜色)
                    .clickEffect({level:ClickEffectLevel.LIGHT,scale:0.8})
                    .onClick(()=>{
                      if(this.日程提醒列表[n].完成){
                        this.日程提醒列表.splice(n,1)
                      }
                      else{
                        this.日程提醒列表[n].完成=true
                      }
                    })
                }.backgroundColor(color.卡片颜色).width('100%')
                .margin({top:4,bottom:4}).padding(8)
                .borderRadius(8)
                .onClick(()=>{
                  this.弹窗='日程提醒'
                  this.日程提醒选择=i
                })

              }.padding({left:16,right:16})

          })
        }.width('100%').layoutWeight(1)
        .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
        .expandSafeArea()
      }
      else{
        Text('没有日程提醒').fontColor(color.小字颜色).layoutWeight(1)
      }

      Blank().height(8)
      Row(){
        TextArea({placeholder:'请输入日程提醒',text:this.日程提醒输入})
          .fontColor(color.文字颜色).placeholderColor(color.小字颜色).backgroundColor(color.表头颜色)
          .constraintSize({minHeight:36,maxHeight:360})
          .borderRadius(4)
          .layoutWeight(1)
          .onChange((i:string)=>{this.日程提醒输入=i})
        Blank().width(8)
        Button('保存')
          .width(64).height(36)
          .borderRadius(4)
          .onClick(()=>{
            if(!this.日程提醒输入)return
            this.日程提醒列表.unshift(new 日程提醒_类(this.日程提醒输入,0))
            this.日程提醒输入=''
          })
      }.alignItems(VerticalAlign.Bottom)
      .margin({left:16,right:16})

    }.height('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .expandSafeArea()
  }
  @Builder
  日程提醒弹窗(){
    Column() {
      if(this.日程提醒选择){
        if(this.日程提醒选择.日期){Text(this.具体日期显示(this.日程提醒选择.日期)).fontSize(12).fontColor(color.小字颜色)}
        else{Text('全局日程提醒').fontSize(12).fontColor(color.小字颜色)}
        Text(){
          Span(this.日程提醒选择.内容).fontSize(12)
        }.layoutWeight(1)


      }
      else{
        Text('日程提醒已被删除或错误').layoutWeight(1)
      }
    }.卡片().缓入动画()
  }
  // endregion
  // region #界面
    // region #顶栏
    @Builder
    顶栏界面(){
      Row(){
        Row() {
          Button('设置').按钮().顶栏按钮().onClick(()=>{this.弹窗='设置'})
          Button('百宝箱').按钮().顶栏按钮().onClick(()=>{this.弹窗='百宝箱'})
          Button(this.姓名).按钮().顶栏按钮().onClick(()=>{this.弹窗='控制台'})
        }.顶栏().shadow(color.阴影重)
        Button().position({right:8})
          .backgroundColor(color.卡片颜色).shadow(color.阴影重)
          .height(36).aspectRatio(1)
          .clickEffect({level:ClickEffectLevel.LIGHT,scale:0.8})
          .onClick(()=>{this.getUIContext().getRouter().replaceUrl({url: 'pages/Index' }).catch()})
      }.width('100%').zIndex(1).justifyContent(FlexAlign.Center)
    }
    // endregion
    // region #弹窗
    @Builder
    弹窗界面(){
      Stack(){
        Column().height('100%').width('100%').backdropBlur(12).backgroundColor('rgba(0,0,0,0.2)').expandSafeArea()
          .transition(TransitionEffect.OPACITY.animation({duration: 150,curve: Curve.EaseOut}))
          .onClick(()=>{this.弹窗=''})

        Column() {
          this.设置选项('深色模式','深色模式','切换主题需点击右上角圆点刷新页面')
          // this.设置选项('课程通知','课程通知','没权限，做不了，，，')
          this.设置选项('开发者模式','开发者模式')
        }.卡片().justifyContent(FlexAlign.Center) .visibility(this.弹窗=='设置'?Visibility.Visible:Visibility.None).缓入动画()

        Column() {
          List(){
            ForEach(this.百宝箱列表,(i:百宝箱_类型)=>{
              ListItem(){
                Column(){
                  Image(i.图标).width(64).aspectRatio(1)
                    .clickEffect({level:ClickEffectLevel.LIGHT,scale:0.8})
                    .onClick(()=>{
                      this.getUIContext().getRouter().pushUrl({url:'pages/box/'+i.路径})
                    })
                  Text(i.文本).fontColor(color.文字颜色)
                }
              }
            })
          }.constraintSize({maxHeight:256}).lanes(2).alignListItem(ListItemAlign.Center)
        }.卡片().visibility(this.弹窗=='百宝箱'?Visibility.Visible:Visibility.None).缓入动画().justifyContent(FlexAlign.Center)

        // Column() {
        //   Web({ src: 'https://lovelysharks3.github.io/sharkweb/', controller: new webview.WebviewController() })
        //     .height('100%').width('100%').javaScriptAccess(true).domStorageAccess(true)
        // } .visibility(this.弹窗=='百宝箱'?Visibility.Visible:Visibility.None).缓入动画()

        Column() {
          Text('智慧教务').h1().margin(4)
          TextInput({placeholder:'学号(智慧教务的账号)',text:$$this.用户名}).输入框().margin({top:6,bottom:4})
          TextInput({placeholder:'密码(智慧教务的密码)',text:$$this.密码}).输入框().margin({top:4,bottom:12})
          this.loginbutton('登录')
        }.卡片() .visibility(this.弹窗=='控制台'?Visibility.Visible:Visibility.None).缓入动画()

        if(this.弹窗=='日程提醒'){this.日程提醒弹窗()}

      }.transition(
          TransitionEffect.OPACITY
            .animation({
              duration: 150,
              curve: Curve.EaseOut
            })
        )
    }

    // endregion
    // region #文章
    @Builder
    文章界面(){
      Scroll(this.滚动条){
        if(this.文章渐显计数){
          Column(){
            ForEach(this.文章列表,(i:文章_类型,n:number)=>{

              Column() {
                if(i.类型=='文本') {
                  Text(i.标题).h1().width('100%')
                  Text(i.内容).h2()
                }
                else if(i.类型=='控制台') {
                  Column()  {
                    Text(i.标题).h1().width('100%')
                    Text(this.控制台变量).h2()
                  }
                }
                else if(i.类型=='轮播图'){
                  Text(i.标题).h2().width('100%').textOverflow({overflow:TextOverflow.MARQUEE}).marqueeOptions({start:true,step:6,fadeout:true})
                  Stack(){
                    Swiper(){
                      Column(){Image($r('app.media.shark_png')).aspectRatio(1)}.margin({bottom:32})
                      Column(){Image($r('app.media.startIcon')).aspectRatio(1)}.margin({bottom:32})
                      Column(){Image($r('app.media.foreground')).aspectRatio(1)}.margin({bottom:32})
                    }.height('100%').width('100%').margin({bottom:-16})
                    .autoPlay(true).displayArrow({arrowColor:Color.Gray,arrowSize:32})
                    .indicator(new DotIndicator().color(color.小字颜色).selectedColor(color.文字颜色))
                    ForEach([90,-90],(i:number)=>{
                      Stack().width(16).height('100%').position(i==90 ? {left:0}:{right:0})
                        .linearGradient({angle:i, colors:[[color.卡片颜色,0],['#00'+color.卡片颜色.slice(1),1]]})
                    })
                  }.height(150).margin({top:2})
                }
                else if (i.类型=='课表'){
                  智慧教务.课表({
                    主题:color,
                    日程提醒列表:this.日程提醒列表,
                    内部功能:this.课表功能,
                  }).margin(-16)
                }
              }.卡片().文章().visibility(!i.隐藏&&this.文章渐显计数>n?Visibility.Visible:Visibility.None)

            })
          }.padding({top:36})
        }

      }.expandSafeArea().height('100%').align(Alignment.Top)
      .scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
    }
    // endregion
  // endregion
  // region 开始与返回
  onBackPress(): boolean{
    if (!this.弹窗) return false
    this.弹窗='';return true
  }
  aboutToAppear() {
    if(this.设置['深色模式']===true){color=主题.深色}
    this.文章渐显()
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE)
    // this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET)
    window.getLastWindow(this.getUIContext().getHostContext()).then(res=>{
      // res.on('keyboardHeightChange', (h: number) => {
      //   this.键盘避让 = h   // h 是键盘高度 px
      // })
    // res.setWindowLayoutFullScreen(true).catch()
    res.setWindowSystemBarProperties({isStatusBarLightIcon:true,isNavigationBarLightIcon:true}).catch()
    }).catch()
  }
  // endregion
  build() {
    Stack(){
      ScrollBar({scroller:this.滚动条}).position({right:-2}).zIndex(10).hitTestBehavior(HitTestMode.None)
      Stack(){
        this.顶栏界面()
        Swiper(){
          this.文章界面()
          if(this.设置['开发者模式']){Column(){
              Column(){
                TextArea({text:$$this.备忘录}).卡片().文章().fontColor(color.文字颜色).transition(TransitionEffect.IDENTITY)
              }
          }.height('100%').padding({top:42})}
          this.日程提醒页面()

        }.expandSafeArea().width('100%').indicator(false)
      }.alignContent(Alignment.Top).height('100%').width('100%')

      if(this.弹窗){this.弹窗界面()}

    }.backgroundColor(color.背景颜色).foregroundColor(color.文字颜色)
    .width('100%').height('100%').expandSafeArea()
  }
}
