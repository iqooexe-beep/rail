import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RailFastApp());
}

class RailFastApp extends StatelessWidget {
  const RailFastApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'RailFast BD',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16A36A), brightness: Brightness.dark),
      scaffoldBackgroundColor: const Color(0xFF0B1110),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF101B17), foregroundColor: Colors.white),
      cardTheme: const CardThemeData(color: Color(0xFF14211B), elevation: 0),
    ),
    home: const HomeScreen(),
  );
}

class Journey {
  const Journey({required this.from, required this.to, required this.date, required this.train, required this.travelClass, required this.passengers, required this.preference, required this.otherCoach, required this.savedAt});
  final String from, to, date, train, travelClass, preference, savedAt;
  final int passengers;
  final bool otherCoach;
  Map<String, dynamic> toJson() => {'from': from, 'to': to, 'date': date, 'train': train, 'travelClass': travelClass, 'passengers': passengers, 'preference': preference, 'otherCoach': otherCoach, 'savedAt': savedAt};
  factory Journey.fromJson(Map<String, dynamic> j) => Journey(
    from: j['from'] as String? ?? '', to: j['to'] as String? ?? '', date: j['date'] as String? ?? '',
    train: j['train'] as String? ?? 'Any train', travelClass: j['travelClass'] as String? ?? 'Shovon',
    passengers: (j['passengers'] as num?)?.toInt() ?? 1, preference: j['preference'] as String? ?? 'Any available seats',
    otherCoach: j['otherCoach'] as bool? ?? true, savedAt: j['savedAt'] as String? ?? '',
  );
}

class JourneyStore {
  static const key = 'railfast_journeys_v1';
  static Future<List<Journey>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).whereType<Map<String, dynamic>>().map(Journey.fromJson).toList().reversed.toList();
    } catch (_) { return []; }
  }
  static Future<void> save(Journey j) async {
    final p = await SharedPreferences.getInstance();
    final old = await load();
    await p.setString(key, jsonEncode([j, ...old].reversed.map((e) => e.toJson()).toList()));
  }
  static Future<void> remove(int index) async {
    final items = await load();
    if (index < 0 || index >= items.length) return;
    items.removeAt(index);
    final p = await SharedPreferences.getInstance();
    await p.setString(key, jsonEncode(items.reversed.map((e) => e.toJson()).toList()));
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  bool loading = true;
  List<Journey> journeys = [];
  @override
  void initState() { super.initState(); refresh(); }
  Future<void> refresh() async {
    final data = await JourneyStore.load();
    if (mounted) setState(() { journeys = data; loading = false; });
  }
  Future<void> createJourney() async {
    final j = await Navigator.push<Journey>(context, MaterialPageRoute(builder: (_) => const JourneyForm()));
    if (j == null) return;
    await JourneyStore.save(j);
    await refresh();
  }
  Future<void> openRailway() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const RailwayScreen()));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Row(children: [Icon(Icons.train), SizedBox(width: 8), Text('RailFast BD')])),
    body: IndexedStack(index: tab, children: [
      Dashboard(journeys: journeys, loading: loading, onPlan: createJourney, onOpen: openRailway),
      History(journeys: journeys, onDelete: (i) async { await JourneyStore.remove(i); await refresh(); }),
      const SettingsScreen(),
    ]),
    floatingActionButton: tab == 0 ? FloatingActionButton.extended(onPressed: createJourney, icon: const Icon(Icons.add), label: const Text('Plan journey')) : null,
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.history), label: 'History'),
      NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
    ]),
  );
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.journeys, required this.loading, required this.onPlan, required this.onOpen});
  final List<Journey> journeys;
  final bool loading;
  final VoidCallback onPlan, onOpen;
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF176B4C), Color(0xFF123A2C)])), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Your journey, better organised.', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      SizedBox(height: 8), Text('Prepare your route and preferences, then continue securely on the official Railway website.'),
    ])),
    const SizedBox(height: 14),
    ActionCard(icon: Icons.edit_road, title: 'Plan a journey', subtitle: 'Route, date, train, class and passengers', onTap: onPlan),
    const SizedBox(height: 10),
    ActionCard(icon: Icons.open_in_browser, title: 'Open official booking', subtitle: 'Sign in and complete the booking yourself', onTap: onOpen),
    const SizedBox(height: 20),
    Text('Recent journeys', style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 8),
    if (loading) const Center(child: CircularProgressIndicator())
    else if (journeys.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('No saved journeys yet. Plan your first journey.')))
    else ...journeys.take(3).map((j) => JourneyTile(journey: j)),
    const SizedBox(height: 14),
    const SafetyCard(),
  ]);
}

class ActionCard extends StatelessWidget {
  const ActionCard({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(child: ListTile(
    leading: CircleAvatar(backgroundColor: const Color(0xFF245A43), child: Icon(icon, color: Colors.white)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right), onTap: onTap,
  ));
}

class SafetyCard extends StatelessWidget {
  const SafetyCard({super.key});
  @override
  Widget build(BuildContext context) => const Card(child: Padding(padding: EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(Icons.verified_user_outlined, color: Color(0xFF69D6A0)), SizedBox(width: 10),
    Expanded(child: Text('RailFast does not read or store Railway passwords, OTPs, passenger form values or payment details. Login, verification and payment stay under your control.')),
  ])));
}

class JourneyForm extends StatefulWidget {
  const JourneyForm({super.key});
  @override
  State<JourneyForm> createState() => _JourneyFormState();
}
class _JourneyFormState extends State<JourneyForm> {
  final form = GlobalKey<FormState>();
  final from = TextEditingController(), to = TextEditingController(), train = TextEditingController();
  DateTime date = DateTime.now().add(const Duration(days: 7));
  int passengers = 1;
  String travelClass = 'Shovon', preference = 'Any available seats';
  bool otherCoach = true;
  @override
  void dispose() { from.dispose(); to.dispose(); train.dispose(); super.dispose(); }
  Future<void> pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final d = await showDatePicker(context: context, initialDate: date.isBefore(today) ? today : date, firstDate: today, lastDate: today.add(const Duration(days: 90)));
    if (d != null) setState(() => date = d);
  }
  void save() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(context, Journey(
      from: from.text.trim(), to: to.text.trim(),
      date: '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      train: train.text.trim().isEmpty ? 'Any train' : train.text.trim(),
      travelClass: travelClass, passengers: passengers, preference: preference,
      otherCoach: otherCoach, savedAt: DateTime.now().toIso8601String(),
    ));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Plan journey')),
    body: Form(key: form, child: ListView(padding: const EdgeInsets.all(16), children: [
      TextFormField(controller: from, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'From station', border: OutlineInputBorder()), validator: (v) => v == null || v.trim().isEmpty ? 'Enter departure station' : null),
      const SizedBox(height: 12),
      TextFormField(controller: to, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'To station', border: OutlineInputBorder()), validator: (v) => v == null || v.trim().isEmpty ? 'Enter destination station' : null),
      const SizedBox(height: 12),
      Card(child: ListTile(title: const Text('Journey date'), subtitle: Text('${date.day}/${date.month}/${date.year}'), trailing: const Icon(Icons.calendar_month), onTap: pickDate)),
      const SizedBox(height: 12),
      TextFormField(controller: train, decoration: const InputDecoration(labelText: 'Preferred train (optional)', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: travelClass, decoration: const InputDecoration(labelText: 'Class', border: OutlineInputBorder()), items: const ['Shovon','Shovon Chair','First Seat','First Berth','Snigdha','AC Seat','AC Berth'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) { if (v != null) setState(() => travelClass = v); }),
      const SizedBox(height: 12),
      Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Row(children: [
        const Expanded(child: Text('Passengers (maximum 4)')),
        IconButton(onPressed: passengers > 1 ? () => setState(() => passengers--) : null, icon: const Icon(Icons.remove_circle_outline)),
        Text('$passengers'),
        IconButton(onPressed: passengers < 4 ? () => setState(() => passengers++) : null, icon: const Icon(Icons.add_circle_outline)),
      ]))),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: preference, decoration: const InputDecoration(labelText: 'Seat preference', border: OutlineInputBorder()), items: const ['Window seats first','Adjacent seats first','Any available seats'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) { if (v != null) setState(() => preference = v); }),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Allow another coach if needed'), subtitle: const Text('Preference only; actual allocation depends on Railway.'), value: otherCoach, onChanged: (v) => setState(() => otherCoach = v)),
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: save, icon: const Icon(Icons.save), label: const Text('Save journey')),
    ])),
  );
}

class JourneyTile extends StatelessWidget {
  const JourneyTile({super.key, required this.journey});
  final Journey journey;
  @override
  Widget build(BuildContext context) => Card(child: ListTile(
    leading: const Icon(Icons.train),
    title: Text('${journey.from} → ${journey.to}'),
    subtitle: Text('${journey.date} • ${journey.travelClass} • ${journey.passengers} passenger(s)\n${journey.preference}${journey.otherCoach ? ' • other coach allowed' : ''}'),
    isThreeLine: true,
  ));
}

class History extends StatelessWidget {
  const History({super.key, required this.journeys, required this.onDelete});
  final List<Journey> journeys;
  final ValueChanged<int> onDelete;
  @override
  Widget build(BuildContext context) => journeys.isEmpty
    ? const Center(child: Text('Your saved journeys will appear here.'))
    : ListView.builder(padding: const EdgeInsets.all(12), itemCount: journeys.length, itemBuilder: (context, i) => Dismissible(
      key: ValueKey('${journeys[i].savedAt}-$i'), direction: DismissDirection.endToStart,
      background: Container(color: Colors.red.shade800, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
      onDismissed: (_) => onDelete(i), child: JourneyTile(journey: journeys[i]),
    ));
}

class RailwayScreen extends StatefulWidget {
  const RailwayScreen({super.key});
  @override
  State<RailwayScreen> createState() => _RailwayScreenState();
}
class _RailwayScreenState extends State<RailwayScreen> {
  late final WebViewController controller;
  bool busy = true, inspecting = false;
  String titleText = 'Official Railway website', pageUrl = 'https://eticket.railway.gov.bd/login';
  String stage = 'Loading', hint = 'Opening Bangladesh Railway website.', seatSummary = '';

  static const stageJs = r"""
(() => {
 const visible=e=>{if(!e)return false;const r=e.getBoundingClientRect(),s=getComputedStyle(e);return r.width>0&&r.height>0&&s.display!=='none'&&s.visibility!=='hidden'&&Number(s.opacity||1)>0};
 const has=q=>Array.from(document.querySelectorAll(q)).some(visible);
 let stage='Website',hint='You are viewing the official Railway website.';
 if(has('.rec-otp')){stage='OTP verification';hint='Enter and verify OTP yourself on the official website.';}
 else if(has('#pname0')||has('#confirm_button')){stage='Passenger details';hint='Review and submit passenger details yourself.';}
 else if(has('#select-bogie')&&has('.btn-seat')){stage='Coach and seats';hint='Seat status is a live snapshot and can change.';}
 else if(has('.btn-seat')||has('#boardingpoint')){stage='Seat selection';hint='Review seats and boarding point on the official page.';}
 else if(has('#dest_from')&&has('#dest_to')&&has('#doj')){stage='Journey search';hint='Enter journey details and press SEARCH TRAINS yourself.';}
 else if(location.pathname.includes('/booking/train/search')){stage='Train results';hint='Review train results and open a coach yourself.';}
 else if(has('input[type=password]')){stage='Login';hint='Sign in directly. RailFast does not read your password.';}
 const seats=Array.from(document.querySelectorAll('.btn-seat')).filter(visible);
 const available=seats.filter(e=>e.classList.contains('seat-available')).length;
 const booked=seats.filter(e=>e.classList.contains('seat-booked')).length;
 const sel=document.querySelector('#select-bogie');
 const coach=sel&&sel.selectedOptions.length?sel.selectedOptions[0].textContent.trim():'';
 return JSON.stringify({stage,hint,available,booked,total:seats.length,coach});
})()
""";

  static const inspectJs = r"""
(() => {
 const clean=s=>(s||'').replace(/\s+/g,' ').trim().slice(0,100);
 const redact=s=>clean(s).replace(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi,'[email hidden]').replace(/(?:\+?88)?01[3-9]\d{8}\b/g,'[phone hidden]').replace(/\b\d{10,17}\b/g,'[number hidden]');
 const visible=e=>{const r=e.getBoundingClientRect(),s=getComputedStyle(e);return r.width>0&&r.height>0&&s.display!=='none'&&s.visibility!=='hidden'};
 const controls=Array.from(document.querySelectorAll('button,a,input,select,textarea,[role=button]')).filter(visible).slice(0,160).map((e,i)=>{
  const r=e.getBoundingClientRect();let label=e.getAttribute('aria-label')||e.getAttribute('placeholder')||e.getAttribute('title')||'';
  if(!label&&e.id){const l=document.querySelector('label[for="'+CSS.escape(e.id)+'"]');if(l)label=l.innerText;}
  if(!label&&!e.matches('input,textarea'))label=e.innerText||e.textContent||'';
  let link='';if(e.tagName==='A'&&e.getAttribute('href')){try{const u=new URL(e.getAttribute('href'),location.href);link=u.origin+u.pathname;}catch(_){}}
  return {index:i,tag:e.tagName.toLowerCase(),type:e.getAttribute('type')||'',id:clean(e.id),name:clean(e.getAttribute('name')),label:redact(label),className:clean(typeof e.className==='string'?e.className:''),link,bounds:{x:Math.round(r.x),y:Math.round(r.y),width:Math.round(r.width),height:Math.round(r.height)}};
 });
 const headings=Array.from(document.querySelectorAll('h1,h2,h3')).filter(visible).slice(0,20).map(e=>redact(e.innerText||e.textContent));
 return JSON.stringify({reportVersion:1,page:{title:document.title,origin:location.origin,path:location.pathname},headings,controls,note:'No input values, passwords, OTPs, cookies, local storage or session tokens are collected.'});
})()
""";

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (url) { if (mounted) setState(() { busy = true; pageUrl = safeUrl(url); }); },
        onPageFinished: (url) async {
          final t = await controller.getTitle();
          if (!mounted) return;
          setState(() { busy = false; titleText = t ?? 'Official Railway website'; pageUrl = safeUrl(url); });
          await refreshStage();
        },
        onWebResourceError: (_) { if (mounted) setState(() => busy = false); },
      ))
      ..loadRequest(Uri.parse('https://eticket.railway.gov.bd/login'));
  }
  String safeUrl(String raw) { try { final u=Uri.parse(raw); return '${u.scheme}://${u.host}${u.path}'; } catch (_) { return 'URL unavailable'; } }

  Future<void> refreshStage() async {
    try {
      var raw=(await controller.runJavaScriptReturningResult(stageJs)).toString();
      try { final v=jsonDecode(raw); if(v is String) raw=v; } catch (_) {}
      final d=jsonDecode(raw) as Map<String,dynamic>;
      if(!mounted)return;
      final total=(d['total'] as num?)?.toInt()??0;
      final coach=(d['coach'] as String? ?? '').trim();
      setState(() {
        stage=d['stage'] as String? ?? 'Website';
        hint=d['hint'] as String? ?? '';
        seatSummary=total>0?'${coach.isEmpty?'Current coach':coach}: ${d['available']} available, ${d['booked']} booked (visible snapshot).':'';
      });
    } catch (_) { if(mounted)setState(() {stage='Website';hint='Page stage could not be detected. Use the official page normally.';seatSummary='';}); }
  }
  Future<bool> goBack() async { if(await controller.canGoBack()){await controller.goBack();return false;}return true; }

  Future<void> inspect() async {
    if(inspecting||busy)return;
    setState(()=>inspecting=true);
    try {
      var raw=(await controller.runJavaScriptReturningResult(inspectJs)).toString();
      try { final v=jsonDecode(raw); if(v is String)raw=v; } catch (_) {}
      final report=const JsonEncoder.withIndent('  ').convert(jsonDecode(raw));
      if(!mounted)return;
      await showModalBottomSheet<void>(context:context,isScrollControlled:true,builder:(ctx)=>SafeArea(child:Padding(padding:const EdgeInsets.all(16),child:SizedBox(height:MediaQuery.of(ctx).size.height*.78,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        const Text('Sanitized page inspection',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),const Text('Input values, passwords, OTPs, cookies and session tokens are excluded. Review before sharing.'),
        const SizedBox(height:8),Expanded(child:SingleChildScrollView(child:SelectableText(report,style:const TextStyle(fontFamily:'monospace',fontSize:11)))),
        FilledButton.icon(onPressed:()=>SharePlus.instance.share(ShareParams(text:'RailFast BD inspection\nPage: $pageUrl\n\n$report',subject:'RailFast BD inspection')),icon:const Icon(Icons.share),label:const Text('Share report')),
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close')),
      ])))));
    } catch(e) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Inspection failed: $e')));
    } finally { if(mounted)setState(()=>inspecting=false); }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop:false,
    onPopInvokedWithResult:(didPop,result) async { if(!didPop&&await goBack()&&mounted)Navigator.pop(context); },
    child:Scaffold(
      appBar:AppBar(title:Text(titleText,maxLines:1,overflow:TextOverflow.ellipsis),actions:[
        IconButton(onPressed:busy?null:refreshStage,icon:const Icon(Icons.sync),tooltip:'Refresh status'),
        IconButton(onPressed:()=>controller.reload(),icon:const Icon(Icons.refresh),tooltip:'Reload'),
      ]),
      body:Column(children:[
        if(busy)const LinearProgressIndicator(),
        Container(width:double.infinity,padding:const EdgeInsets.all(12),color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[const Icon(Icons.route,size:18),const SizedBox(width:8),Expanded(child:Text(stage,style:const TextStyle(fontWeight:FontWeight.bold))),TextButton(onPressed:busy?null:inspect,child:const Text('INSPECT'))]),
          Text(hint,style:const TextStyle(fontSize:12)),
          if(seatSummary.isNotEmpty)Padding(padding:const EdgeInsets.only(top:4),child:Text(seatSummary,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600))),
        ])),
        Expanded(child:WebViewWidget(controller:controller)),
        const Padding(padding:EdgeInsets.all(8),child:Text('You control login, CAPTCHA, OTP, passenger submission and payment.',textAlign:TextAlign.center,style:TextStyle(fontSize:11))),
      ]),
    ),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState()=>_SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  static const storage=FlutterSecureStorage();
  final token=TextEditingController(), chat=TextEditingController();
  bool ready=false, showToken=false, saving=false;
  @override
  void initState(){super.initState();load();}
  Future<void> load() async {
    token.text=await storage.read(key:'telegram_bot_token')??'';
    chat.text=await storage.read(key:'telegram_chat_id')??'';
    if(mounted)setState(()=>ready=true);
  }
  Future<void> save() async {
    setState(()=>saving=true);
    try {
      await storage.write(key:'telegram_bot_token',value:token.text.trim());
      await storage.write(key:'telegram_chat_id',value:chat.text.trim());
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Telegram settings saved securely on this device.')));
    } finally {if(mounted)setState(()=>saving=false);}
  }
  Future<void> test() async {
    if(token.text.trim().isEmpty||chat.text.trim().isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter both Telegram settings first.')));return;}
    try {
      final r=await http.post(Uri.parse('https://api.telegram.org/bot${token.text.trim()}/sendMessage'),body:{'chat_id':chat.text.trim(),'text':'RailFast BD test notification.'}).timeout(const Duration(seconds:15));
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(r.statusCode==200?'Telegram test sent.':'Telegram returned HTTP ${r.statusCode}.')));
    } catch (_) {if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Telegram connection failed.')));}
  }
  Future<void> clear() async {
    await storage.delete(key:'telegram_bot_token');await storage.delete(key:'telegram_chat_id');token.clear();chat.clear();
    if(mounted){setState((){});ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Telegram settings cleared.')));}
  }
  @override
  void dispose(){token.dispose();chat.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>!ready?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[
    Text('Telegram notifications',style:Theme.of(context).textTheme.titleLarge),
    const SizedBox(height:8),
    const Text('Optional test notification settings. Stored in Android secure storage, not in project files.'),
    const SizedBox(height:14),
    TextField(controller:token,obscureText:!showToken,decoration:InputDecoration(labelText:'Telegram bot token',border:const OutlineInputBorder(),suffixIcon:IconButton(onPressed:()=>setState(()=>showToken=!showToken),icon:Icon(showToken?Icons.visibility_off:Icons.visibility)))),
    const SizedBox(height:12),
    TextField(controller:chat,decoration:const InputDecoration(labelText:'Telegram chat ID',border:OutlineInputBorder())),
    const SizedBox(height:14),
    FilledButton(onPressed:saving?null:save,child:Text(saving?'Saving...':'Save settings')),
    OutlinedButton.icon(onPressed:test,icon:const Icon(Icons.send),label:const Text('Send test notification')),
    TextButton(onPressed:clear,child:const Text('Clear Telegram settings')),
    const SizedBox(height:16),const SafetyCard(),
  ]);
}
