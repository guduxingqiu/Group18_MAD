import 'package:flutter/material.dart';

String tr(
  BuildContext context,
  String text, [
  Map<String, Object> values = const {},
]) => trForLanguage(Localizations.localeOf(context).languageCode, text, values);

String trForLanguage(
  String language,
  String text, [
  Map<String, Object> values = const {},
]) {
  final translations = _strings[text];
  var result = switch (language) {
    'ms' => translations?[0] ?? text,
    'zh' => translations?[1] ?? text,
    _ => text,
  };
  for (final entry in values.entries) {
    result = result.replaceAll('{${entry.key}}', entry.value.toString());
  }
  return result;
}

class Tr extends StatelessWidget {
  const Tr(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) =>
      Text(tr(context, text), style: style, textAlign: textAlign);
}

const _strings = <String, List<String>>{
  'Anonymous user': ['Pengguna tanpa nama', '匿名用户'],
  'Name unavailable': ['Nama tidak tersedia', '暂无用户名'],
  'Hide my username in reviews and activity logs. My account stays linked to this report.':
      [
        'Sembunyikan nama pengguna saya dalam semakan dan log aktiviti. Akaun saya kekal dipautkan kepada laporan ini.',
        '在审核和活动记录中隐藏用户名。此报告仍与我的账号关联。',
      ],
  'Search reports': ['Cari laporan', '搜索报告'],
  'Search activity': ['Cari aktiviti', '搜索活动'],
  'All statuses': ['Semua status', '全部状态'],
  'All actions': ['Semua tindakan', '全部操作'],
  'The reporter can see this reason.': [
    'Pelapor boleh melihat sebab ini.',
    '报告人可查看此原因。',
  ],
  'Role changed. Refresh and try again.': [
    'Peranan berubah. Muat semula dan cuba lagi.',
    '角色已更改，请刷新后重试。',
  ],
  'Show sidebar': ['Tunjukkan bar sisi', '展开侧栏'],
  'Hide sidebar': ['Sembunyikan bar sisi', '收起侧栏'],
  'All roles': ['Semua peranan', '全部角色'],
  'Diseases': ['Penyakit', '疾病种类'],
  'Track local outbreaks, report symptoms and follow your review status.': [
    'Pantau wabak setempat, laporkan gejala dan semak status laporan anda.',
    '查看本地疫情，报告症状并跟踪审核进度。',
  ],
  'Zoom in': ['Zum masuk', '放大'],
  'Fit cases': ['Paparkan semua kes terpilih', '显示筛选的病例'],
  '1 km radius': ['Jejari 1 km', '半径 1 公里'],
  'Zoom out': ['Zum keluar', '缩小'],
  'Custom range': ['Julat tersuai', '自定义日期范围'],
  'Reviewed': ['Disemak', '已审核'],
  'Report details': ['Butiran laporan', '报告详情'],
  'Symptoms': ['Gejala', '症状'],
  'Location': ['Lokasi', '位置'],
  'Status': ['Status', '状态'],
  'Review decision': ['Keputusan semakan', '审核结果'],
  'Recent activity': ['Aktiviti terkini', '最近活动'],
  'Review details are unavailable for this earlier report.': [
    'Butiran semakan tidak tersedia untuk laporan terdahulu ini.',
    '这份早期报告没有审核详情。',
  ],
  'All dates': ['Semua tarikh', '全部日期'],
  'Last 7 days': ['7 hari terakhir', '最近 7 天'],
  'Last 30 days': ['30 hari terakhir', '最近 30 天'],
  'No matches': ['Tiada padanan', '无匹配结果'],
  'Clear filters': ['Kosongkan penapis', '清除筛选'],
  'Submitted': ['Dihantar', '已提交'],
  'Role changed': ['Peranan ditukar', '角色已更改'],
  'Activity': ['Aktiviti', '活动'],
  'Date and time': ['Tarikh dan masa', '日期和时间'],
  'By': ['Oleh', '操作人'],
  'Role': ['Peranan', '角色'],
  'Search users': ['Cari pengguna', '搜索用户'],
  'Refresh users': ['Muat semula pengguna', '刷新用户'],
  'No matching users': ['Tiada pengguna sepadan', '无匹配用户'],
  'Verify email': ['Sahkan e-mel', '验证邮箱'],
  'Verify your email before continuing.': [
    'Sahkan e-mel anda sebelum meneruskan.',
    '请先验证邮箱再继续。',
  ],
  'Verification email sent.': ['E-mel pengesahan telah dihantar.', '验证邮件已发送。'],
  'I verified my email': ['Saya telah mengesahkan e-mel', '我已验证邮箱'],
  'Resend verification email': ['Hantar semula e-mel pengesahan', '重新发送验证邮件'],
  'Open the verification link in your email, then return here. Check your spam folder or resend the email if needed.':
      [
        'Buka pautan pengesahan dalam e-mel anda, kemudian kembali ke sini. Semak folder spam atau hantar semula e-mel jika perlu.',
        '打开邮件中的验证链接，然后返回这里。如有需要，请检查垃圾邮件或重新发送。',
      ],
  'Sign in again to verify your email.': [
    'Log masuk semula untuk mengesahkan e-mel anda.',
    '请重新登录以验证邮箱。',
  ],
  'Could not send the verification email. Try again.': [
    'E-mel pengesahan tidak dapat dihantar. Cuba lagi.',
    '无法发送验证邮件，请重试。',
  ],
  'Could not check email verification. Try again.': [
    'Pengesahan e-mel tidak dapat disemak. Cuba lagi.',
    '无法检查邮箱验证状态，请重试。',
  ],
  'Use Gmail, Outlook, Hotmail, Live, Yahoo, Ymail, iCloud, or Me.': [
    'Gunakan Gmail, Outlook, Hotmail, Live, Yahoo, Ymail, iCloud atau Me.',
    '请使用 Gmail、Outlook、Hotmail、Live、Yahoo、Ymail、iCloud 或 Me 邮箱。',
  ],
  'Use 8 or more characters, an uppercase letter, a number, and a symbol.': [
    'Gunakan sekurang-kurangnya 8 aksara, satu huruf besar, satu nombor dan satu simbol.',
    '请至少输入 8 个字符，包含大写字母、数字和符号。',
  ],
  'Show password': ['Tunjukkan kata laluan','显示密码'],
  'Hide password': ['Sembunyikan kata laluan','隐藏密码'],
  'Change password': ['Tukar kata laluan','更改密码'],
  'Old password': ['Kata laluan lama','旧密码'],
  'New password': ['Kata laluan baharu','新密码'],
  'Confirm new password': ['Sahkan kata laluan baharu','确认新密码'],
  'Old password is incorrect.': ['Kata laluan lama salah.','旧密码不正确。'],
  'Password changed.': ['Kata laluan telah ditukar.','密码已更改。'],
  'Sign in again to change your password.': ['Log masuk semula untuk menukar kata laluan anda.','请重新登录以更改密码。'],
  'Enter your password': ['Masukkan kata laluan anda', '请输入密码'],
  'Confirm your password': ['Sahkan kata laluan anda', '请确认密码'],
  'Username': ['Nama pengguna', '用户名'],
  'Enter your username': ['Masukkan nama pengguna anda', '请输入用户名'],
  'Did you mean @gmail.com? Check the email address.': [
    'Maksud anda @gmail.com? Semak alamat e-mel.',
    '你是指 @gmail.com 吗？请检查邮箱地址。',
  ],
  'Could not check the password policy. Try again.': [
    'Syarat kata laluan tidak dapat disemak. Cuba lagi.',
    '无法检查密码规则，请重试。',
  ],
  'Your password is shorter than the required minimum.': [
    'Kata laluan anda terlalu pendek.',
    '密码长度低于最低要求。',
  ],
  'Your password is longer than the allowed maximum.': [
    'Kata laluan anda terlalu panjang.',
    '密码长度超过上限。',
  ],
  'Add a lowercase letter to your password.': [
    'Tambah huruf kecil pada kata laluan anda.',
    '请在密码中加入小写字母。',
  ],
  'Add an uppercase letter to your password.': [
    'Tambah huruf besar pada kata laluan anda.',
    '请在密码中加入大写字母。',
  ],
  'Add a number to your password.': [
    'Tambah nombor pada kata laluan anda.',
    '请在密码中加入数字。',
  ],
  'Add an allowed symbol to your password, such as ! or #.': [
    'Tambah simbol yang dibenarkan, seperti ! atau #.',
    '请在密码中加入允许的符号，例如 ! 或 #。',
  ],
  'Your password does not meet the current requirements.': [
    'Kata laluan anda tidak memenuhi syarat semasa.',
    '密码不符合当前要求。',
  ],
  'Reviews': ['Semakan', '报告审核'],
  'Admin tools': ['Alat pentadbir', '管理工具'],
  'Change username': ['Tukar nama pengguna', '修改用户名'],
  'Use 2 to 50 characters.': ['Gunakan 2 hingga 50 aksara.', '请输入 2 至 50 个字符。'],
  'Could not change your name. Try again.': [
    'Nama tidak dapat ditukar. Cuba lagi.',
    '无法修改用户名，请重试。',
  ],
  'Saving…': ['Sedang menyimpan…', '正在保存…'],
  'Save': ['Simpan', '保存'],
  "Red Zone check unavailable": [
    "Semakan Zon Merah tidak tersedia",
    "无法检查红色警戒区",
  ],
  "Checking your area...": ["Sedang menyemak kawasan anda...", "正在检查你所在的区域…"],
  "Looking for verified outbreaks near you": [
    "Sedang mencari wabak yang disahkan berhampiran anda",
    "正在查找你附近已核实的疫情",
  ],
  "Red Zone: you are near an outbreak": [
    "Zon Merah: Anda berada berhampiran kawasan wabak",
    "红色警戒区：你附近有疫情",
  ],
  "{count} verified case(s) within 1 km. Avoid stagnant water and crowded places.":
      [
        "{count} kes disahkan dalam lingkungan 1 km. Elakkan air bertakung dan tempat sesak.",
        "1 公里内有 {count} 例已核实病例。请避开积水和人群密集场所。",
      ],
  "No verified outbreak within 1 km": [
    "Tiada wabak disahkan dalam lingkungan 1 km",
    "1 公里内暂无已核实的疫情",
  ],
  "No verified cases reported yet": [
    "Belum ada kes disahkan dilaporkan",
    "暂无已核实的病例报告",
  ],
  "Nearest outbreak area is about {distance} km away": [
    "Kawasan wabak terdekat kira-kira {distance} km dari sini",
    "最近的疫情区域距此约 {distance} 公里",
  ],
  "Check now": ["Semak sekarang", "立即检查"],
  "Location services are turned off": [
    "Perkhidmatan lokasi dimatikan",
    "定位服务已关闭",
  ],
  "Location permission is needed for Red Zone alerts": [
    "Kebenaran lokasi diperlukan untuk amaran Zon Merah",
    "红色警戒区提醒需要定位权限",
  ],
  "Location permission was denied": ["Kebenaran lokasi ditolak", "定位权限已被拒绝"],
  "Could not get your location. Try again.": [
    "Lokasi anda tidak dapat dikesan. Cuba lagi.",
    "无法获取你的位置，请重试。",
  ],
  "Could not load nearby clinics. Please try again.": [
    "Klinik berdekatan tidak dapat dimuatkan. Sila cuba lagi.",
    "无法加载附近的诊所，请重试。",
  ],
  "Live clinic data is unavailable. These are DEMO places, not real facilities.":
      [
        "Data klinik semasa tidak tersedia. Lokasi ini hanyalah contoh.",
        "当前无法获取诊所数据。以下地点仅供演示。",
      ],
  "This list is for convenience only and is not medical advice. In an emergency, call 999.":
      [
        "Senarai ini untuk rujukan sahaja dan bukan nasihat perubatan. Dalam kecemasan, hubungi 999.",
        "此列表仅供参考，不构成医疗建议。紧急情况请拨打 999。",
      ],
  "This app does not give medical advice or diagnoses. Reports are reviewed by health officers. In an emergency, call 999.":
      [
        "Aplikasi ini tidak memberikan nasihat perubatan atau diagnosis. Laporan disemak oleh pegawai kesihatan. Dalam kecemasan, hubungi 999.",
        "此应用不提供医疗建议或诊断。报告由卫生官员审核。紧急情况请拨打 999。",
      ],
  "Hospital": ["Hospital", "医院"],
  "Clinic": ["Klinik", "诊所"],
  "Call": ["Hubungi", "拨打电话"],
  "Directions": ["Arah perjalanan", "路线"],
  "Admin": ["Pentadbir", "管理员"],
  "This is recorded in the audit trail. The user must log in again for the new role to take effect.":
      [
        "Perubahan ini direkodkan dalam jejak audit. Pengguna perlu log masuk semula untuk menggunakan peranan baharu.",
        "此操作会记入审计记录。用户重新登录后，新角色才会生效。",
      ],
  "{name} is now {role}": [
    "{name} kini berperanan sebagai {role}",
    "{name} 的角色已更改为{role}",
  ],
  "{name} (you)": ["{name} (anda)", "{name}（你）"],
  "Role changed for user {id}": [
    "Peranan pengguna {id} telah ditukar",
    "用户 {id} 的角色已更改",
  ],
  "Report {id} submitted": ["Laporan {id} telah dihantar", "报告 {id} 已提交"],
  "Report {id} approved": ["Laporan {id} telah diluluskan", "报告 {id} 已批准"],
  "Report {id} rejected": ["Laporan {id} telah ditolak", "报告 {id} 已拒绝"],
  "Report {id} updated": ["Laporan {id} telah dikemas kini", "报告 {id} 已更新"],
  "By {user}": ["Oleh {user}", "操作人：{user}"],
  "Reason: {reason}": ["Sebab: {reason}", "原因：{reason}"],
  "Queued {date}": ["Dalam giliran sejak {date}", "{date} 加入发送队列"],
  "Anonymous on public feed": ["Tanpa nama pada paparan awam", "在公开页面匿名显示"],
  "Your report is saved on this device. The app will retry while it is open.": [
    "Laporan anda disimpan pada peranti ini. Aplikasi akan cuba menghantarnya semula semasa dibuka.",
    "报告已保存在此设备。应用打开时会重试发送。",
  ],
  "Report submitted. Waiting for health officer review.": [
    "Laporan telah dihantar dan sedang menunggu semakan pegawai kesihatan.",
    "报告已提交，正在等待卫生官员审核。",
  ],
  "Could not load your notification setting.": [
    "Tetapan makluman anda tidak dapat dimuatkan.",
    "无法加载通知设置。",
  ],
  "Could not update report alerts on this device.": [
    "Makluman laporan tidak dapat dikemas kini pada peranti ini.",
    "无法更新此设备的报告通知设置。",
  ],
  "Could not request a reset. Try again.": [
    "Permintaan tetapan semula gagal. Cuba lagi.",
    "无法请求重置密码，请重试。",
  ],
  "Could not create your profile. Please try again.": [
    "Profil anda tidak dapat dicipta. Sila cuba lagi.",
    "无法创建个人资料，请重试。",
  ],
  "Connect to the internet to load your profile.": [
    "Sambung ke internet untuk memuatkan profil anda.",
    "请连接互联网以加载个人资料。",
  ],
  "Account profile not found": ["Profil akaun tidak ditemui", "未找到账号资料"],
  "Invalid email or password": ["E-mel atau kata laluan tidak sah", "邮箱或密码有误"],
  "This email is already registered": ["E-mel ini telah didaftarkan", "此邮箱已注册"],
  "Password is too weak (at least 6 characters)": [
    "Kata laluan terlalu lemah (sekurang-kurangnya 6 aksara)",
    "密码太弱，请至少输入 6 个字符",
  ],
  "No internet connection": ["Tiada sambungan internet", "无网络连接"],
  "Too many attempts. Please try again later": [
    "Terlalu banyak percubaan. Sila cuba lagi kemudian",
    "尝试次数过多，请稍后重试",
  ],
  "Something went wrong. Please try again.": [
    "Ralat berlaku. Sila cuba lagi.",
    "出现错误，请重试。",
  ],
  "Could not restore your session. Please sign in.": [
    "Sesi anda tidak dapat dipulihkan. Sila log masuk.",
    "无法恢复会话，请登录。",
  ],
  "You do not have permission to do that": [
    "Anda tidak mempunyai kebenaran untuk tindakan ini",
    "你没有权限执行此操作",
  ],
  "Server error. Please try again.": [
    "Ralat pelayan. Sila cuba lagi.",
    "服务器出错，请重试。",
  ],
  "You cannot change your own role": [
    "Anda tidak boleh menukar peranan sendiri",
    "你不能更改自己的角色",
  ],
  "No connection. Please try again when you are online.": [
    "Tiada sambungan. Sila cuba lagi apabila dalam talian.",
    "无网络连接，请联网后重试。",
  ],
  "Could not load users": [
    "Senarai pengguna tidak dapat dimuatkan",
    "无法加载用户列表",
  ],
  "Could not change the role": ["Peranan tidak dapat ditukar", "无法更改角色"],
  "The photo is too large. Please choose a smaller one.": [
    "Foto terlalu besar. Sila pilih foto yang lebih kecil.",
    "照片太大，请选择较小的照片。",
  ],
  "Report not found": ["Laporan tidak ditemui", "未找到报告"],
  "This report has already been reviewed": [
    "Laporan ini telah disemak",
    "此报告已审核",
  ],
  "Could not confirm the decision. Refresh and try again.": [
    "Keputusan tidak dapat disahkan. Muat semula dan cuba lagi.",
    "无法确认审核结果，请刷新后重试。",
  ],
  "Could not load reports": ["Laporan tidak dapat dimuatkan", "无法加载报告"],
  "Could not update the report": ["Laporan tidak dapat dikemas kini", "无法更新报告"],
  "Could not load the photo": ["Foto tidak dapat dimuatkan", "无法加载照片"],
  "Please choose a disease and get your location": [
    "Sila pilih penyakit dan dapatkan lokasi anda",
    "请选择疾病并获取你的位置",
  ],
  "You have too many unsent reports. Connect to the internet so they can be sent first.":
      [
        "Terlalu banyak laporan belum dihantar. Sambung ke internet untuk menghantarnya dahulu.",
        "待发送的报告过多。请先联网发送这些报告。",
      ],
  "Could not submit the report. Please try again.": [
    "Laporan tidak dapat dihantar. Sila cuba lagi.",
    "无法提交报告，请重试。",
  ],
  "Live report updates are unavailable. Pull down to refresh.": [
    "Kemas kini laporan secara langsung tidak tersedia. Tarik ke bawah untuk memuat semula.",
    "无法实时更新报告，请下拉刷新。",
  ],
  "Could not read reports saved on this device.": [
    "Laporan yang disimpan pada peranti ini tidak dapat dibaca.",
    "无法读取此设备上保存的报告。",
  ],
  "Offline. Reports are still saved on this device.": [
    "Di luar talian. Laporan masih disimpan pada peranti ini.",
    "当前离线，报告仍保存在此设备。",
  ],
  "Could not sync reports. Try again.": [
    "Laporan tidak dapat disegerakkan. Cuba lagi.",
    "无法同步报告，请重试。",
  ],
  "Report review update": ["Kemas kini semakan laporan", "报告审核结果"],
  "Report review updates": ["Kemas kini semakan laporan", "报告审核通知"],
  "Approval and rejection updates for your reports": [
    "Keputusan kelulusan dan penolakan laporan anda",
    "接收报告批准和拒绝通知",
  ],
  "{count} approved": ["{count} diluluskan", "{count} 份已批准"],
  "{count} rejected": ["{count} ditolak", "{count} 份已拒绝"],
  "{summary}. Open My reports to see your results.": [
    "{summary}. Buka Laporan saya untuk melihat keputusan.",
    "{summary}。请打开“我的报告”查看结果。",
  ],
  "Red Zone alerts": ["Amaran Zon Merah", "红色警戒区提醒"],
  "Warnings when you are near a verified outbreak": [
    "Amaran apabila anda berhampiran wabak yang disahkan",
    "在你接近已核实的疫情区域时发出提醒",
  ],
  "Red Zone warning": ["Amaran Zon Merah", "红色警戒区警告"],
  "{count} verified case(s) reported within 1 km of your location. Take precautions and avoid stagnant water or crowded areas.":
      [
        "{count} kes disahkan dalam lingkungan 1 km dari lokasi anda. Ambil langkah berjaga-jaga dan elakkan air bertakung atau kawasan sesak.",
        "你所在位置 1 公里内报告了 {count} 例已核实病例。请做好防护，避开积水或人群密集区域。",
      ],
  'System': ['Sistem', '跟随系统'],
  'Reason (optional)': ['Sebab (pilihan)', '原因（选填）'],
  'Reason (required)': ['Sebab (wajib)', '原因（必填）'],
  'Search by name or email': ['Cari mengikut nama atau e-mel', '按姓名或邮箱搜索'],
  'Change role': ['Tukar peranan', '更改角色'],
  'Make {role}': ['Jadikan {role}', '设为{role}'],
  "Dashboard": ["Papan pemuka", "概览"],
  "Outbreak map": ["Peta wabak", "疫情地图"],
  "My reports": ["Laporan saya", "我的报告"],
  "Profile": ["Profil", "个人资料"],
  "Profile & settings": ["Profil dan tetapan", "个人资料与设置"],
  "Theme": ["Tema", "主题"],
  "Light": ["Cerah", "浅色"],
  "Dark": ["Gelap", "深色"],
  "Language": ["Bahasa", "语言"],
  "Sign out": ["Log keluar", "退出登录"],
  "Could not sign out. Try again.": [
    "Gagal log keluar. Cuba lagi.",
    "退出登录失败，请重试。",
  ],
  "Verified cases": ["Kes disahkan", "已核实病例"],
  "Pending review": ["Menunggu semakan", "待审核"],
  "Verified cases by disease": ["Kes disahkan mengikut penyakit", "按疾病统计已核实病例"],
  "No verified cases yet": ["Belum ada kes disahkan", "暂无已核实病例"],
  "Review reports": ["Semak laporan", "审核报告"],
  "Pending Reports": ["Laporan belum disemak", "待审核报告"],
  "Audit Trail": ["Jejak audit", "审计记录"],
  "Manage Users": ["Urus pengguna", "管理用户"],
  "Report symptoms": ["Laporkan gejala", "报告症状"],
  "Report Symptoms": ["Laporkan gejala", "报告症状"],
  "Report": ["Laporan", "报告"],
  "All diseases": ["Semua penyakit", "全部疾病"],
  "Disease": ["Penyakit", "疾病"],
  "No verified cases to show.": [
    "Tiada kes disahkan untuk dipaparkan.",
    "没有可显示的已核实病例。",
  ],
  "Exact locations are hidden to protect privacy.": [
    "Lokasi tepat disembunyikan untuk privasi.",
    "为保护隐私，精确位置已隐藏。",
  ],
  "Waiting to send": ["Menunggu penghantaran", "待发送"],
  "Saved on this device.": ["Disimpan pada peranti ini.", "已保存在此设备。"],
  "Sending…": ["Sedang menghantar…", "正在发送…"],
  "Send now": ["Hantar sekarang", "立即发送"],
  "Queued": ["Dalam giliran", "待发送"],
  "No submitted reports yet.": ["Belum ada laporan yang dihantar.", "暂无已提交报告。"],
  "Loading reports…": ["Memuatkan laporan…", "正在加载报告…"],
  "Approved": ["Diluluskan", "已批准"],
  "Rejected": ["Ditolak", "已拒绝"],
  "Account role": ["Peranan akaun", "账号角色"],
  "Public": ["Orang awam", "普通用户"],
  "Health officer": ["Pegawai kesihatan", "卫生官员"],
  "Administrator": ["Pentadbir", "管理员"],
  "Reset password": ["Tetapkan semula kata laluan", "重置密码"],
  "Report review alerts": ["Makluman semakan laporan", "报告审核通知"],
  "Get device alerts for approvals and rejections. Results are always available in My reports.":
      [
        "Terima makluman keputusan pada peranti. Semak keputusan dalam Laporan saya.",
        "接收批准或拒绝通知。你也可以在“我的报告”查看结果。",
      ],
  "Sign in to view your profile.": [
    "Log masuk untuk melihat profil anda.",
    "请登录后查看个人资料。",
  ],
  "Create Account": ["Cipta akaun", "创建账号"],
  "Full name": ["Nama penuh", "姓名"],
  "Email": ["E-mel", "邮箱"],
  "Password": ["Kata laluan", "密码"],
  "Confirm password": ["Sahkan kata laluan", "确认密码"],
  "Register": ["Daftar", "注册"],
  "Login": ["Log masuk", "登录"],
  "Forgot password?": ["Lupa kata laluan?", "忘记密码？"],
  "Don't have an account? Register": ["Tiada akaun? Daftar", "没有账号？立即注册"],
  "Account email": ["E-mel akaun", "账号邮箱"],
  "Send reset link": ["Hantar pautan tetapan semula", "发送重置链接"],
  "Done": ["Selesai", "完成"],
  "If an account exists for that email, a password reset link will arrive shortly.":
      [
        "Jika e-mel itu berdaftar, pautan tetapan semula akan dihantar.",
        "如果该邮箱已注册，你将收到密码重置链接。",
      ],
  "Enter your email": ["Masukkan e-mel anda", "请输入邮箱"],
  "Enter a valid email": ["Masukkan e-mel yang sah", "请输入有效邮箱"],
  "Enter a valid email address": [
    "Masukkan alamat e-mel yang sah",
    "请输入有效的邮箱地址",
  ],
  "Enter your name": ["Masukkan nama anda", "请输入姓名"],
  "At least 6 characters": ["Sekurang-kurangnya 6 aksara", "至少输入 6 个字符"],
  "Passwords do not match": ["Kata laluan tidak sepadan", "两次输入的密码不一致"],
  "Cancel": ["Batal", "取消"],
  "Confirm": ["Sahkan", "确认"],
  "Approve": ["Luluskan", "批准"],
  "Reject": ["Tolak", "拒绝"],
  "Approve report?": ["Luluskan laporan?", "批准报告？"],
  "Reject report?": ["Tolak laporan?", "拒绝报告？"],
  "No reports waiting for review": [
    "Tiada laporan menunggu semakan",
    "没有待审核报告",
  ],
  "Tap the photo to enlarge": ["Ketik foto untuk membesarkan", "点按照片查看大图"],
  "No activity yet": ["Belum ada aktiviti", "暂无活动"],
  "Change role?": ["Tukar peranan?", "更改角色？"],
  "Try again": ["Cuba lagi", "重试"],
  "Retry": ["Cuba semula", "重试"],
  "Suspected disease": ["Penyakit disyaki", "疑似疾病"],
  "Describe your symptoms": ["Jelaskan gejala anda", "描述你的症状"],
  "Remove photo": ["Buang foto", "移除照片"],
  "Camera": ["Kamera", "相机"],
  "Gallery": ["Galeri", "相册"],
  "Get my location": ["Dapatkan lokasi saya", "获取我的位置"],
  "Report anonymously": ["Lapor tanpa nama", "匿名报告"],
  "Your name is hidden on the public feed": [
    "Nama anda disembunyikan daripada paparan awam",
    "公开信息中会隐藏你的姓名",
  ],
  "Submit Report": ["Hantar laporan", "提交报告"],
  "Choose a disease": ["Pilih penyakit", "请选择疾病"],
  "Please write at least 10 characters": [
    "Tulis sekurang-kurangnya 10 aksara",
    "请至少输入 10 个字符",
  ],
  "Nearby Clinics & Hospitals": ["Klinik dan hospital berdekatan", "附近的诊所与医院"],
  "No clinics found nearby": ["Tiada klinik berdekatan ditemui", "附近没有找到诊所"],
  "Dengue Fever": ["Demam denggi", "登革热"],
  "Tuberculosis (TB)": ["Tuberkulosis (TB)", "结核病"],
  "Leptospirosis": ["Leptospirosis", "钩端螺旋体病"],
  "Hepatitis B & C": ["Hepatitis B dan C", "乙型及丙型肝炎"],
  "Influenza & Pneumonia": ["Influenza dan pneumonia", "流感和肺炎"],
  "Welcome, {name}": ["Selamat datang, {name}", "欢迎，{name}"],
  "{count} verified": ["{count} kes disahkan", "{count} 例已核实"],
  "{count} verified case(s) in this area": [
    "{count} kes disahkan di kawasan ini",
    "此区域有 {count} 例已核实病例",
  ],
  "Reported by: {user}": ["Dilaporkan oleh: {user}", "报告人：{user}"],
  "Time: {time}": ["Masa: {time}", "时间：{time}"],
};
