import { http } from '@kit.NetworkKit'
import { preferences } from '@kit.ArkData'
import { 主题 } from './color'
import { notificationManager } from '@kit.NotificationKit'

let color = 主题.浅色

// region #类型声明
interface 课表0_类型 {
  data: 课表1_类型
}
interface 课表1_类型{
  list:课表_类型[]
}
export interface 课表_类型{
  id:number
  course:string
  DayIndex:number
  endNode:number
  jckssj:string
  jcjssj:string
  date:string
  teacherName:string
  spaceName:string
  week:number
}
interface 课程时间0_类型 {
  data: Record<string,课程时间_类型>
}
interface 课程时间_类型{
  jcskkssj:string
  jcskjssj:string
}
interface 登录0_类型{
  code:number
  data:登录1_类型
  msg:string
}
interface 登录1_类型{
  userInfo:登录_类型
}
export interface 登录_类型{
  realname:string
  username:string
  token:string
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
// endregion
// region #css
@Extend(Text) function 格子(行n:number=-1,列n:number=-1){
  .layoutWeight(1)
  .border({width:{right:列n===6?0:1,bottom:行n===7?0:1},color:color.线条颜色})
  .fontSize(7)
  .fontColor(color.文字颜色)
  .fontWeight(行n===0||列n===-1?500:400)
  .textAlign(TextAlign.Center)
  .height('100%')
  .backgroundColor(行n===0||列n===-1?color.表头颜色:Color.Transparent)
}
@Extend(Column) function 卡片(){
  .reverse(true)
  .margin(8)
  .padding({top:16,bottom:16})
  .borderRadius(16)
  .backgroundColor(color.背景颜色)
  .shadow(color.阴影)
}
// endregion
export class 内部功能{
  登录:(username:string, password:string)=>void = ()=>{}
  // 重登录:()=>void = ()=>{}
}

@Component
export struct 课表{
  //region #变量声明
  主题 = 主题.浅色
  内部功能:内部功能 = new 内部功能()

  日程提醒缓存:preferences.Preferences=preferences.getPreferencesSync(this.getUIContext().getHostContext(),{name:'notebook'})
  用户信息缓存:preferences.Preferences=preferences.getPreferencesSync(this.getUIContext().getHostContext(),{name:'user'})
  本地课表缓存:preferences.Preferences=preferences.getPreferencesSync(this.getUIContext().getHostContext(),{name:'schedule'})
  readonly 开学时间 = Date.parse('2026-09-07T00:00:00')
  @State 时间戳:number = Date.now()
  @State 周数指针:number= Math.ceil((this.时间戳-this.开学时间)/1000/60/60/24/7)
  @State 课表:课表_类型[]|null=null
  // @State 最近课表:课表_类型[]|null=null
  @State 表头时间:string[] = this.本地课表缓存.getSync('表头时间',[]) as string[]
  @State 表头日期:number[] = [];
  @State 课程提示:string= '';@State 进度条:number=0
  @State 当前课程:null|课表_类型=null
  @State 学期:string='2026-2027-1';登录状态:boolean=false
  // endregion
  // region #自定义组件
  @Builder
  学期菜单(){
    Column({space:10}){
      ForEach(['2026-2027','2056-2026','2024-2025'],(i:string)=>{
        Row(){
          ForEach([i,i],(i:string,n:number)=>{
            Button(i){
              Column(){
                Text(i+'-'+(n+1))
                Text(n===0?'冬令制':'夏令制')
              }
            }.height(60).layoutWeight(1).padding(0).margin({top:2,bottom:2,left:8,right:8})
              .fontColor(color.文字颜色).backgroundColor(color.表头颜色)
            .onClick(()=>{this.学期=i+'-'+(n+1)})
          })
        }
      })
    }.padding(8)
  }
  // endregion
  // region #请求课表
  get(周数:number){
    let 请求 = http.createHttp()
    请求.request(`https://lovelysharks3.github.io/sharkweb/%E5%85%AC%E5%91%8A/%E8%AF%BE%E8%A1%A8(${周数}).json`, {
      usingProxy: false,
      usingCache: false
    })
      .then(res=>{
        let data:课表_类型[] = (JSON.parse(res.result.toString()) as 课表0_类型).data.list
        if(!data)return
        this.本地课表缓存.putSync(String(周数),data)
        this.本地课表缓存.flush()
        if(周数!==this.周数指针)return
        this.课表=data
        this.更新()
      })
      .catch(()=>{/*this.课程提示= '课表请求错误'*/})
      .finally(()=>{
        请求.destroy()
    })
  }
  获取课程时间(){
    let 时间显示 =(时间:string)=>{
      let 小时 = Number(时间.split(':')[0])
      小时>12&&(小时-=12)
      return String(小时) + ':' + 时间.split(':')[1]
    }
    let 请求 = http.createHttp()
    请求.request(`https://lovelysharks3.github.io/sharkweb/%E5%85%AC%E5%91%8A/ScheduleTime.json`, {
      usingProxy: false,
      usingCache: false
    })
      .then(res=>{
        let data:课程时间0_类型 = JSON.parse(res.result.toString())
        Object.keys(data.data).forEach((key:string)=>{
          if(Number(key)%2===1){this.表头时间.push('\n'+时间显示(data.data[key].jcskkssj))}
          if(Number(key)%2===0){this.表头时间[this.表头时间.length-1]+='-'+时间显示(data.data[key].jcskjssj)}
        })
        this.本地课表缓存.putSync('表头时间',this.表头时间)
        this.本地课表缓存.flush()
      })
      .catch(()=>{})
      .finally(()=>{
        请求.destroy()
      })
  }
  //endregion
  // region #智慧教务
  请求课表时间(dqz:number=Math.ceil((this.时间戳-this.开学时间)/1000/60/60/24/7)){
    let 时间显示 =(时间:string)=>{
      let 小时 = Number(时间.split(':')[0])
      小时>12&&(小时-=12)
      return String(小时) + ':' + 时间.split(':')[1]
    }

    if(!this.登录状态)return
    let 请求 = http.createHttp()
    请求.request(`https://jw-api.fjpit.com/api/scheduleTime`, {
      usingProxy: false, usingCache: false,
      method:http.RequestMethod.POST,
      header: {
        "User-Agent": "SharkWeb/1.0 (HarmonyOS)",
        "content-type": "application/json",
        "ba-token":this.用户信息缓存.getSync('token',''),
        "cookie":this.用户信息缓存.getSync('cookie',''),
      },
      extraData: JSON.stringify({dqz})
    })
      .then(res=>{
        let data:课程时间0_类型 = JSON.parse(res.result.toString())
        Object.keys(data.data).forEach((key:string)=>{
          if(Number(key)%2===1){this.表头时间.push('\n'+时间显示(data.data[key].jcskkssj))}
          if(Number(key)%2===0){this.表头时间[this.表头时间.length-1]+='-'+时间显示(data.data[key].jcskjssj)}
        })
        this.本地课表缓存.putSync('表头时间',this.表头时间)
        this.本地课表缓存.flush()
      })
      .catch(()=>{this.弹窗提示('获取课表失败，请刷新！',4000)})
      .finally(()=>{
        请求.destroy()
      })
  }
  请求最近课表(week:number=this.周数指针, semester:string=this.学期){
    return
    if(!this.登录状态)return
    const 请求课表i = (week:number, semester:string)=>{
      let 请求 = http.createHttp()
      return 请求.request(`https://jw-api.fjpit.com/api/schedule`, {
        usingProxy: false, usingCache: false,
        method:http.RequestMethod.POST,
        header: {
          "User-Agent": "SharkWeb/1.0 (HarmonyOS)",
          "content-type": "application/json",
          "ba-token":this.用户信息缓存.getSync('token',''),
          "cookie":this.用户信息缓存.getSync('cookie',''),
        },
        extraData: JSON.stringify({semester,week,showxxq:0})
      })
        .then(res=>{
          let data:课表_类型[] = (JSON.parse(res.result.toString()) as 课表0_类型).data.list
          if(!data)return []
          this.本地课表缓存.putSync(String(week),data)
          this.本地课表缓存.flush()
          if(week==this.周数指针){
            this.课表=data
            this.更新()
          }
          return data
        })
        .finally(()=>{
          请求.destroy()
        })
    }

    Promise.all([请求课表i(week,semester),请求课表i(week+1,semester)])
      .then(data=>{
      // this.最近课表=[...data[0],...data[1]]
    })
      .catch(()=>{this.弹窗提示('获取课表失败，请刷新！',4000)})
  }

  请求课表(week:number=this.周数指针, semester:string=this.学期){
    if(!this.登录状态)return
    // const 当前周 = Math.ceil((this.时间戳-this.开学时间)/1000/60/60/24/7)
    // if(week===当前周||week===当前周+1){
    //   console.info('1')
    //   this.请求最近课表(当前周)
    //   return
    // }
    let 请求 = http.createHttp()
    请求.request(`https://jw-api.fjpit.com/api/schedule`, {
      usingProxy: false, usingCache: false,
      method:http.RequestMethod.POST,
      header: {
        "User-Agent": "SharkWeb/1.0 (HarmonyOS)",
        "content-type": "application/json",
        "ba-token":this.用户信息缓存.getSync('token',''),
        "cookie":this.用户信息缓存.getSync('cookie',''),
      },
      extraData: JSON.stringify({semester,week,showxxq:0})
    })
      .then(res=>{
        let data:课表_类型[] = (JSON.parse(res.result.toString()) as 课表0_类型).data.list
        if(!data)return
        this.本地课表缓存.putSync(String(week),data)
        this.本地课表缓存.flush()
        if(week!==this.周数指针)return
        this.课表=data
        this.更新()
      })
      .catch(()=>{this.弹窗提示('获取课表失败，请刷新！',4000)})
      .finally(()=>{
        请求.destroy()
      })
  }
  重登录(token:string=this.用户信息缓存.getSync('token','') as string,cookie:string=this.用户信息缓存.getSync('cookie','') as string){
    if(!token||!cookie)return
    let 请求 = http.createHttp()
    请求.request(`https://jw-api.fjpit.com/api/auth/getUserInfo`, {
      usingProxy: false, usingCache: false,
      header:{
        "User-Agent": "SharkWeb/1.0 (HarmonyOS)",
        "ba-token":token,
        "cookie":cookie,
      }
    })
      .then(res=>{
        let data:登录0_类型 = JSON.parse(res.result.toString())
        if(data.code===1){
          AppStorage.setOrCreate('姓名',data.data.userInfo.realname)
          this.登录状态=true
          this.请求课表()
          this.请求课表时间()
        }
        else{
          this.弹窗提示(data.msg,4000)
          this.用户信息缓存.deleteSync('token')
          this.用户信息缓存.flush()
        }
      })
      .catch(()=>{this.弹窗提示('登录失败，请刷新！',4000)})
      .finally(()=>{
        请求.destroy()
      })
  }
  登录(username:string,password:string){
    let 请求 = http.createHttp()
    请求.request(`https://jw-api.fjpit.com/api/auth/login`, {
      usingProxy: false, usingCache: false,
      method:http.RequestMethod.POST,
      header: {
        "User-Agent": "SharkWeb/1.0 (HarmonyOS)",
        "content-type": "application/json",
      },
      extraData: JSON.stringify({username, password})
    })
      .then(res=>{
        let data:登录0_类型 = JSON.parse(res.result.toString())
        if(data.code===1){
          if(res.header['set-cookie']){
            this.用户信息缓存.putSync('cookie',String(res.header['set-cookie']).split(';')[0])
          }
          this.弹窗提示('登录成功！\n欢迎回来：'+data.data.userInfo.realname)
          AppStorage.setOrCreate('姓名',data.data.userInfo.realname)
          this.用户信息缓存.putSync('学号',username)
          this.用户信息缓存.putSync('token',data.data.userInfo.token)
          this.用户信息缓存.flush()
          this.登录状态=true
          this.请求课表()
          this.请求课表时间()
        }
        else{
          this.弹窗提示(data.msg,4000)
        }
      })
      .catch(()=>{this.弹窗提示('网络错误，登录失败！',4000)})
      .finally(()=>{
        请求.destroy()
      })
  }
  // endregion
  // region #加载更新课表
  表头日期显示(n:number){
    if(!this.表头日期[n])return ''
    let 时间 = new Date(this.表头日期[n])
    return `\n${时间.getMonth()+1}.${时间.getDate()}`
    // return `\n${this.表头日期[n].split('-')[1]}.${this.表头日期[n].split('-')[2]}`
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
  加载(周数:number=this.周数指针){
    this.表头日期=[];
    [0,1,2,3,4,5,6].forEach((_i:number,n:number)=>{
      let data = this.开学时间 + 24*60*60*1000*(n+7*(周数-1))
      this.表头日期.push(data)
    })
    this.课表=this.本地课表缓存.getSync(String(周数),null) as 课表_类型[] |null
    this.请求课表(周数)
    this.更新()
    // let 课表 = this.getUIContext().getHostContext()?.resourceManager.getRawFileContentSync(`schedule/schedule(${i}).json`)
    // let 文本 = buffer.from(课表).toString('utf-8')
    // let 对象 = JSON.parse(文本) as 课表0_类型
    // this.课表=对象.data.list
    // this.更新()
  }
  更新(){
    this.当前课程 = null
    let 开始差值 = Infinity,结束差值 = Infinity
    let 课程开始:boolean=false,课程进度:number=0

    if(this.课表){
      for(const 课程 of this.课表){
        let 开始时间差=Date.parse(`${课程.date}T${课程.jckssj}`)-this.时间戳
        let 结束时间差=Date.parse(`${课程.date}T${课程.jcjssj}`)-this.时间戳
        if(开始时间差<=0&&结束时间差>=0){课程开始=true}
        if(开始时间差>=0&&开始时间差<开始差值){开始差值 = 开始时间差}
        if(结束时间差>=0&&结束时间差<结束差值){结束差值 = 结束时间差;this.当前课程=课程}
      }
    }
    const 差值计算 = (差值:number):boolean|number|string=>{
      差值 = Math.ceil(差值/1000/60)
      if (差值===Infinity){return false}
      else if (差值>60*24){return Math.floor(差值/60/24)+'天' +Math.ceil(差值/60)%24+'时'}
      else if (差值>60){return Math.floor(差值/60)+'时'+差值%60+'分'}
      else {return 差值+'分'}
    }
    if(this.当前课程){
      if(课程开始){this.课程提示=`下课倒计时:${差值计算(结束差值)}  -  当前课程:${this.当前课程.course}\n上课地点:${this.当前课程.spaceName || '无'}`;课程进度=100-结束差值/1000/60}
      else{this.课程提示=`上课倒计时:${差值计算(开始差值)}  -  下节课程:${this.当前课程.course}\n上课地点:${this.当前课程.spaceName || '无'}`}//;课程进度=开始差值/1000/60*10;课程进度>100&&(课程进度=0)
    }
    else{
      // if(!this.登录状态){this.课程提示='登录以获取课表...'}
      // else if(!this.最近课表){this.课程提示='数据加载中'}
      // else if(!课表){this.课程提示='课表加载中...'}
      // else{this.课程提示='本周没有课程了\n休息一下吧~'}
      this.课程提示=this.课表?('本周没有课程了\n休息一下吧~'):(this.登录状态?'课表加载中...\n点击课程可查看具体信息':'登录以获取课表...')
    }
    this.进度条=课程进度
  }
  // endregion
  //region #其他函数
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
  // 课程通知(标题:string,内容:string,时间:string){
  //   let 通知:notificationManager.NotificationRequest={
  //     id:1,
  //     content:{
  //       notificationContentType:notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
  //       normal:{title:标题,text:内容+'\n'+时间}
  //     },
  //     autoDeletedTime:Date.now() + 60000,
  //     notificationSlotType:notificationManager.SlotType.CUSTOMER_SERVICE
  //   }
  //   notificationManager.publish(通知,(e)=>{
  //     !e&&this.弹窗提示('通知已创建')
  //   })
  // }
  //endregion
  // region #日程提醒
  日程提醒滑动器:SwiperController=new SwiperController()
  日程提醒控制器:CustomDialogController=new CustomDialogController({
    builder:this.日程提醒,
    customStyle: true,
  })
  @State 日程提醒列表:日程提醒_类[] =[]
  @State 日程提醒日期:number=1
  @State 日程提醒输入:string=''
  红点数量计算(日期:number){
    let 数量 = 0
    this.日程提醒列表.forEach((i)=>{
      if(日期===i.日期&&!i.完成){数量++}
    })
    return 数量
  }

  @Builder
  日程提醒(){
    Column(){
      TextInput({placeholder:'请输入日程提醒',text:this.日程提醒输入})
        .fontColor(color.文字颜色).placeholderColor(color.小字颜色).backgroundColor(color.表头颜色)
        .margin({left:16,right:16,top:8})
        .onChange((i:string)=>{this.日程提醒输入=i})
        .onSubmit(()=>{
          if(!this.日程提醒输入)return
          this.日程提醒列表.push(new 日程提醒_类(this.日程提醒输入,this.日程提醒日期))
          this.日程提醒输入=''
        })
      Swiper(this.日程提醒滑动器){
        ForEach([this.日程提醒日期-1000*60*60*24,this.日程提醒日期,this.日程提醒日期+1000*60*60*24],(日期:number)=>{
          Column(){
            Text(this.具体日期显示(日期)).fontSize(12).fontColor(color.小字颜色)
            if(this.日程提醒列表.find(i=> 日期===i.日期||!i.日期)){
              List(){
                ForEach(this.日程提醒列表,(i:日程提醒_类,n:number)=>{

                  if(日期===i.日期||!i.日期){
                    ListItem(){
                      Row(){
                        Text(){
                          Span(i.内容).fontSize(12).fontColor(color.文字颜色)
                          if(!i.日期){Span('\n全局日程提醒').fontSize(10).fontColor(color.小字颜色)}
                        }.layoutWeight(1)
                        Blank().width(8)
                        Button(this.日程提醒列表[n].完成?'删除':'完成')
                          .margin({left:8})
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
                    }.padding({left:16,right:16})
                  }

                })
              }.width('100%')
            }
            else{
              Text('当前日期没有提醒').fontColor(color.小字颜色).layoutWeight(1)
            }
          }
        })

      }.indicator(false).index(1).loop(false)
      .layoutWeight(1).width('100%')
      .onChange((i:number)=>{
        this.日程提醒滑动器.changeIndex(1,false)
        this.日程提醒日期+=(i-1)*1000*60*60*24
      })

      // TextClock().format('yyyy-M-d E').fontSize(12).fontColor(color.小字颜色)

    }.卡片().height(320)
  }
  @Builder
  红点(数量:number){
    Badge({count:数量,maxCount:9,style:{badgeSize:9,fontSize:6}}){Text('')}.margin(6)
  }
  // endregion
  // region #界面
    // region #午休栏
    @Builder
    午休界面(){
      Row() {
        Text('午休').格子()
        Stack(){
          Progress({value:this.进度条,type:ProgressType.Linear}).backgroundColor(Color.Transparent).color(color.进度条)
            .style({strokeWidth:30,strokeRadius:0})
          Row(){

            Column(){
              Image($rawfile('svg/左箭头.svg')).height('100%').aspectRatio(1).colorFilter(color.文字颜色)
            }.padding({left:6,right:12}).zIndex(1).position({left:0})
            .clickEffect({level:ClickEffectLevel.LIGHT,scale:0.6})
            .onClick(()=>{
              this.周数指针=this.周数指针===1?20:this.周数指针-1
              this.加载()
            })
            Text(this.课程提示).格子(3,6)
            Column(){
              Image($rawfile('svg/右箭头.svg')).height('100%').aspectRatio(1).colorFilter(color.文字颜色)
            }.padding({left:12,right:6}).zIndex(1).position({right:0})
            .clickEffect({level:ClickEffectLevel.LIGHT,scale:0.6})
            .onClick(()=>{
              this.周数指针=this.周数指针===20?1:this.周数指针+1
              this.加载()
            })

          }
        }.layoutWeight(7).onClick(()=>{
          // if(this.当前课程){this.课程通知(this.当前课程.course,`地点：${this.当前课程.spaceName||'无'}`,`开始时间：${this.当前课程.date}T${this.当前课程.jckssj}`)}
        })
      }.height(30)
    }
    // endregion
  // endregion
  // region #开始与返回
  aboutToAppear(){
    color=this.主题
    this.加载()
    this.重登录()
    // console.info('课表 aboutToAppear')
    this.内部功能.登录=(u: string, p: string) => { this.登录(u, p) }

    setInterval(()=>{
      this.时间戳=Date.now()
      AppStorage.setOrCreate('控制台',new Date(this.时间戳).toString())
      if(this.课表) {this.更新()}
    },1000)
  }
  // endregion
  build() {
    Column(){
      Row(){
        Text('学期:'+this.学期).font({size:10,weight:300}).fontColor(color.小字颜色)
        Image($rawfile('svg/展开按钮.svg')).height(10).aspectRatio(1).colorFilter(color.文字颜色)
      }.position({top:-10,left:10})
      .bindMenu(this.学期菜单,{title:'a',backgroundColor:color.表格颜色})

      Column(){
        ForEach([`第${this.周数指针}周`,'第1-2节','第3-4节','午休','第5-6节','第7-8节','第9-10节','第11-12节'],(行i:string,行n:number)=>{

          if(行n===3){this.午休界面()}

          else{
            Row(){
              if(行n===0){
                Text(行i+this.表头日期显示(0)+'-'+this.表头日期显示(6).slice(1)).格子(行n).fontColor(Math.ceil((this.时间戳-this.开学时间)/1000/60/60/24/7)===this.周数指针?color.文字标记:color.文字颜色)
              }
              else{
                Text(行i+(this.表头时间[行n-1]||'')).格子(行n)
              }
              ForEach(['周一','周二','周三','周四','周五','周六','周日'],(列i:string,列n:number)=>{
                if(行n===0){
                  Text(列i+this.表头日期显示(列n)).格子(行n,列n)
                    .overlay(this.红点( this.红点数量计算(this.表头日期[列n])) )
                    .fontColor(this.时间戳-this.表头日期[列n]>=0&&this.时间戳-this.表头日期[列n]<1000*60*60*24?color.文字标记:color.文字颜色)
                    .onClick(()=>{
                      this.日程提醒日期=this.表头日期[列n]
                      this.日程提醒控制器.open()
                    })
                }
                else{
                  Text(this.课表?.find(i=> i.DayIndex===(列n+1)&&i.endNode/2===行n)?.course).格子(行n,列n)
                    .fontColor(this.课表?.find(i=> i.DayIndex===(列n+1)&&i.endNode/2===行n)?.id===this.当前课程?.id?color.文字标记:color.文字颜色)
                    .onClick(()=>{
                      let i = this.课表?.find(i=> i.DayIndex===(列n+1)&&i.endNode/2===行n)
                      i&&this.弹窗提示(`课程：${i.course}\n教师：${i.teacherName||'无'}\n地点：${i.spaceName||'无'}`)
                    })
                }
              })
            }.width('100%').height(40)
          }

        })
      }.borderRadius(12).clip(true)
    }
  }
}