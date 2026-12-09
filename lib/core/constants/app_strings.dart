import 'package:flutter/material.dart';

String tr(
  BuildContext context,
  String text, [
  Map<String, Object> values = const {},
]) {
  final language = Localizations.localeOf(context).languageCode;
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
