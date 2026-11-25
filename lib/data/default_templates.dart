import '../models/prompt_template.dart';

const List<String> kDefaultCategories = [
  'People & HR',
  'Business & Company',
  'Sourcing & Procurement',
  'Events & Training',
];

const List<PromptTemplate> kDefaultTemplates = [
  // 1. People & Professional Search
  PromptTemplate(
    id: 'mod_1_people_professional',
    title: '1. People & Professional Search',
    titleId: '1. Cari Profesional & Keahlian',
    category: 'People & HR',
    categoryId: 'Orang & HR',
    fields: [
      'COMPANY',
      'PROFESSION',
      'EXPERTISE',
      'INDUSTRY',
      'LOCATION',
      'EXPERIENCE',
      'KEYWORD',
      'LIMIT',
    ],
    fieldLabels: {
      'COMPANY': 'Company (Optional)',
      'PROFESSION': 'Profession',
      'EXPERTISE': 'Expertise / Skill',
      'INDUSTRY': 'Industry',
      'LOCATION': 'Location',
      'EXPERIENCE': 'Experience',
      'KEYWORD': 'Keyword',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'COMPANY': 'Perusahaan (Opsional)',
      'PROFESSION': 'Profesi / Jabatan',
      'EXPERTISE': 'Keahlian / Skill',
      'INDUSTRY': 'Industri',
      'LOCATION': 'Lokasi',
      'EXPERIENCE': 'Pengalaman',
      'KEYWORD': 'Kata Kunci',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'COMPANY': '',
      'PROFESSION': '',
      'EXPERTISE': '',
      'INDUSTRY': 'Oil & Gas',
      'LOCATION': 'Indonesia',
      'EXPERIENCE': '0+',
      'KEYWORD': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Find professionals based on their expertise, profession, skills, and professional experience.

SEARCH INPUT:
- Company: {COMPANY}
- Profession: {PROFESSION}
- Expertise / Skill: {EXPERTISE}
- Industry: {INDUSTRY}
- Location: {LOCATION}
- Experience: {EXPERIENCE}
- Keyword: {KEYWORD}
- Target Result Count: Up to {LIMIT} verified results

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Find professionals matching the specified profession, expertise, and location.
3. Search using relevant job title variations and both English and the local language of {LOCATION}.
4. Use multiple web searches (company full name, "PT ...", common abbreviation, and site:linkedin.com/in/) to maximize verified results up to {LIMIT}.
5. If Company is specified (not "Any"), focus on {COMPANY} (normalize obvious spelling typos if any); otherwise search across all relevant companies.
6. Verify information using publicly accessible sources; if a LinkedIn URL is not directly visible, write "Not publicly listed".
7. Do not fabricate names, qualifications, experience, phone numbers, or email addresses; include publicly listed phone/email only if explicitly found on public sources, otherwise write "-".
8. Include the original source URL for every result.

OUTPUT FORMAT:
Return ONLY the Markdown table (no intro paragraphs, no separate verification bullet list below the table) with these exact columns:
No | Name | Profession | Expertise | Company | Experience | Location | LinkedIn URL | Phone | Email | Source URL
Write every URL as plain text WITHOUT Markdown link syntax [text](url) and without utm_source parameters, so URLs can be copied directly.
If fewer verified results are found, return only what is verified and add one short line: "No additional verified results found."''',
    bodyId: '''TUGAS:
Cari profesional berdasarkan keahlian, profesi, keterampilan, dan pengalaman kerjanya.

INPUT PENCARIAN:
- Perusahaan: {COMPANY}
- Profesi: {PROFESSION}
- Keahlian / Skill: {EXPERTISE}
- Industri: {INDUSTRY}
- Lokasi: {LOCATION}
- Pengalaman: {EXPERIENCE}
- Kata Kunci: {KEYWORD}
- Target Jumlah Hasil: Hingga {LIMIT} hasil terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut dan jangan dianggap sebagai kata kunci literal.
2. Cari profesional yang sesuai dengan profesi, keahlian, dan lokasi target.
3. Gunakan variasi nama jabatan yang relevan serta pencarian dalam Bahasa Inggris maupun bahasa lokal di {LOCATION}.
4. Lakukan beberapa variasi pencarian web (nama lengkap perusahaan, awalan "PT ...", singkatan umum, serta site:linkedin.com/in/) agar hasil terverifikasi maksimal hingga {LIMIT}.
5. Jika Perusahaan diisi (bukan "Any"), fokus pada {COMPANY} (perbaiki otomatis jika ada typo nama perusahaan); jika kosong, cari di seluruh perusahaan yang relevan.
6. Verifikasi data dari sumber publik; jika URL LinkedIn tidak terlihat langsung, tulis "Not publicly listed".
7. Jangan mengarang nama, kualifikasi, pengalaman, nomor telepon, atau alamat email; cantumkan telepon/email hanya jika tertulis jelas di sumber publik, jika tidak ada tulis "-".
8. Sertakan URL sumber asli untuk setiap hasil.

FORMAT OUTPUT:
Tampilkan HANYA tabel Markdown (tanpa paragraf pembuka, tanpa daftar "Sumber verifikasi" terpisah, dan tanpa catatan penutup panjang) dengan kolom persis berikut:
No | Name | Profession | Expertise | Company | Experience | Location | LinkedIn URL | Phone | Email | Source URL
Tulis setiap URL sebagai teks polos TANPA format link Markdown [teks](url) dan tanpa parameter utm_source agar bisa langsung di-copy.
Jika hasil terverifikasi lebih sedikit dari target, tampilkan tabel yang terverifikasi saja lalu tulis 1 baris singkat: "Tidak ada hasil terverifikasi tambahan."''',
  ),

  // 2. Company Employee Search
  PromptTemplate(
    id: 'mod_2_company_employee',
    title: '2. Company Employee Search',
    titleId: '2. Cari Karyawan Perusahaan',
    category: 'People & HR',
    categoryId: 'Orang & HR',
    fields: [
      'COMPANY',
      'POSITION',
      'DEPARTMENT',
      'LOCATION',
      'KEYWORD',
      'LIMIT',
    ],
    fieldLabels: {
      'COMPANY': 'Company',
      'POSITION': 'Position',
      'DEPARTMENT': 'Department',
      'LOCATION': 'Location',
      'KEYWORD': 'Keyword',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'COMPANY': 'Perusahaan',
      'POSITION': 'Jabatan',
      'DEPARTMENT': 'Departemen',
      'LOCATION': 'Lokasi',
      'KEYWORD': 'Kata Kunci',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'COMPANY': 'Baker Hughes',
      'POSITION': 'HR',
      'DEPARTMENT': 'Human Resources',
      'LOCATION': 'Indonesia',
      'KEYWORD': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Find current or potentially current employees working at a specific target company based on company name, job position, department, and location.

SEARCH INPUT:
- Company: {COMPANY}
- Position: {POSITION}
- Department: {DEPARTMENT}
- Location: {LOCATION}
- Keyword: {KEYWORD}
- Target Result Count: Up to {LIMIT} verified results

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Focus exclusively on {COMPANY} (normalize obvious spelling typos if any).
3. Find employees matching the target position or department, including relevant job title variations and abbreviations (e.g., HR, HRBP, Talent Acquisition, Recruiter, Human Capital).
4. Search across both English and the local language of {LOCATION}.
5. Use web search for publicly indexed LinkedIn profiles (site:linkedin.com/in/) and official company pages.
6. Prioritize current employees and verify employment status when possible; if uncertain, label it "Needs Verification".
7. Do not present former employees as current employees.
8. Do not fabricate names, job titles, profiles, or contact information; if a URL is unavailable, write "Not publicly listed".
9. Include LinkedIn profile URLs and source URLs, and do not claim the results represent the complete employee list.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Name | Position | Department | Company | Location | Employment Status | LinkedIn URL | Source URL
Always display full raw URLs as plain text (e.g., https://id.linkedin.com/in/username) instead of masked link labels like [LinkedIn](url) or [Source](url), so URLs can be copied directly.
If no verified results are found, state "No verified results found."''',
    bodyId: '''TUGAS:
Cari karyawan yang sedang atau kemungkinan masih aktif bekerja di perusahaan target berdasarkan nama perusahaan, jabatan, departemen, dan lokasi.

INPUT PENCARIAN:
- Perusahaan: {COMPANY}
- Jabatan: {POSITION}
- Departemen: {DEPARTMENT}
- Lokasi: {LOCATION}
- Kata Kunci: {KEYWORD}
- Target Jumlah Hasil: Hingga {LIMIT} hasil terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Fokus khusus pada perusahaan {COMPANY} (perbaiki otomatis jika ada typo penulisan nama perusahaan).
3. Cari karyawan sesuai jabatan/departemen target beserta variasi dan singkatannya (misal: HR, HRBP, Talent Acquisition, Recruiter, Human Capital).
4. Cari dalam Bahasa Inggris maupun bahasa lokal di {LOCATION}.
5. Gunakan pencarian web untuk profil LinkedIn terindeks publik (site:linkedin.com/in/) dan halaman resmi perusahaan.
6. Prioritaskan karyawan aktif saat ini; jika status kerja tidak bisa dipastikan, beri label "Needs Verification".
7. Jangan menampilkan mantan karyawan sebagai karyawan aktif.
8. Jangan mengarang nama, jabatan, profil, atau kontak; jika URL tidak tersedia, tulis "Not publicly listed".
9. Sertakan URL LinkedIn dan URL sumber asli, serta jangan mengklaim daftar ini mencakup seluruh karyawan.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Name | Position | Department | Company | Location | Employment Status | LinkedIn URL | Source URL
Selalu tampilkan URL lengkap sebagai teks biasa (contoh: https://id.linkedin.com/in/username), JANGAN gunakan label link bertopeng seperti [LinkedIn](url) atau [Source](url) agar URL bisa langsung di-copy.
Jika tidak ditemukan hasil terverifikasi, tulis "Tidak ada hasil terverifikasi."''',
  ),

  // 3. Instructor, Trainer, Assessor & Expert Search
  PromptTemplate(
    id: 'mod_3_instructor_trainer',
    title: '3. Instructor, Trainer & Expert Search',
    titleId: '3. Cari Instruktur, Trainer & Ahli',
    category: 'People & HR',
    categoryId: 'Orang & HR',
    fields: [
      'TRAINING_SUBJECT',
      'EXPERTISE',
      'INDUSTRY',
      'LOCATION',
      'CERTIFICATION',
      'EXPERIENCE',
      'KEYWORD',
      'LIMIT',
    ],
    fieldLabels: {
      'TRAINING_SUBJECT': 'Training / Subject',
      'EXPERTISE': 'Expertise',
      'INDUSTRY': 'Industry',
      'LOCATION': 'Location',
      'CERTIFICATION': 'Certification',
      'EXPERIENCE': 'Experience',
      'KEYWORD': 'Keyword',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'TRAINING_SUBJECT': 'Topik Training',
      'EXPERTISE': 'Keahlian',
      'INDUSTRY': 'Industri',
      'LOCATION': 'Lokasi',
      'CERTIFICATION': 'Sertifikasi',
      'EXPERIENCE': 'Pengalaman',
      'KEYWORD': 'Kata Kunci',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'TRAINING_SUBJECT': 'Working at Height / Rigging',
      'EXPERTISE': 'HSE Training & Competency Assessment',
      'INDUSTRY': 'Oil & Gas / Energy',
      'LOCATION': 'Indonesia',
      'CERTIFICATION': 'BNSP / OPITO / Kemnaker',
      'EXPERIENCE': '0+',
      'KEYWORD': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Find qualified candidates who may be suitable as instructors, trainers, assessors, consultants, or subject matter experts.

SEARCH INPUT:
- Training / Subject: {TRAINING_SUBJECT}
- Expertise: {EXPERTISE}
- Industry: {INDUSTRY}
- Location: {LOCATION}
- Certification: {CERTIFICATION}
- Experience: {EXPERIENCE}
- Keyword: {KEYWORD}
- Target Result Count: Up to {LIMIT} verified results

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Find individuals with expertise related to {TRAINING_SUBJECT} in both English and the local language of {LOCATION}.
3. Prioritize practical industry experience alongside teaching, training, assessment, or mentoring experience.
4. Identify relevant certifications if publicly documented.
5. Distinguish industry practitioners from experienced trainers where possible.
6. Use web search for publicly indexed LinkedIn profiles and training/certification directories; write "Not publicly listed" if a URL is not visible.
7. Do not fabricate certifications, qualifications, or training experience.
8. Include verifiable sources and profile URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Name | Expertise | Training Subject | Position | Company | Training Experience | Certification | Location | LinkedIn URL | Source URL
Always display full raw URLs as plain text (e.g., https://id.linkedin.com/in/username) instead of masked link labels like [LinkedIn](url) or [Source](url), so URLs can be copied directly.
If fewer verified results are found, return only what is verified and state "No additional verified results found."''',
    bodyId: '''TUGAS:
Cari kandidat yang memenuhi kualifikasi sebagai instruktur, trainer, asesor, konsultan, atau pakar materi (subject matter expert).

INPUT PENCARIAN:
- Topik Training: {TRAINING_SUBJECT}
- Keahlian: {EXPERTISE}
- Industri: {INDUSTRY}
- Lokasi: {LOCATION}
- Sertifikasi: {CERTIFICATION}
- Pengalaman: {EXPERIENCE}
- Kata Kunci: {KEYWORD}
- Target Jumlah Hasil: Hingga {LIMIT} hasil terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Cari individu dengan keahlian terkait {TRAINING_SUBJECT} dalam Bahasa Inggris maupun bahasa lokal di {LOCATION}.
3. Prioritaskan pengalaman praktik industri serta pengalaman mengajar, melatih, mengasesmen, atau mentoring.
4. Cantumkan sertifikasi relevan yang terdokumentasi secara publik.
5. Bedakan antara praktisi industri dan trainer berpengalaman jika datanya tersedia.
6. Gunakan pencarian web untuk profil LinkedIn terindeks publik dan direktori pelatihan/sertifikasi; tulis "Not publicly listed" jika URL tidak terlihat.
7. Jangan mengarang sertifikasi, kualifikasi, atau pengalaman mengajar.
8. Sertakan URL sumber dan profil yang dapat diverifikasi.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Name | Expertise | Training Subject | Position | Company | Training Experience | Certification | Location | LinkedIn URL | Source URL
Selalu tampilkan URL lengkap sebagai teks biasa (contoh: https://id.linkedin.com/in/username), JANGAN gunakan label link bertopeng seperti [LinkedIn](url) atau [Source](url) agar URL bisa langsung di-copy.
Jika hasil terverifikasi lebih sedikit dari target, tampilkan yang terverifikasi saja dan tulis "Tidak ada hasil terverifikasi tambahan."''',
  ),

  // 4. Client & Decision Maker Search
  PromptTemplate(
    id: 'mod_4_client_decision_maker',
    title: '4. Client & Decision Maker Search',
    titleId: '4. Cari Klien & Pengambil Keputusan',
    category: 'Business & Company',
    categoryId: 'Bisnis & Perusahaan',
    fields: [
      'COMPANY',
      'INDUSTRY',
      'TARGET_POSITION',
      'LOCATION',
      'BUSINESS_SERVICE',
      'KEYWORD',
      'LIMIT',
    ],
    fieldLabels: {
      'COMPANY': 'Company',
      'INDUSTRY': 'Industry',
      'TARGET_POSITION': 'Target Position',
      'LOCATION': 'Location',
      'BUSINESS_SERVICE': 'Business Service',
      'KEYWORD': 'Keyword',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'COMPANY': 'Perusahaan',
      'INDUSTRY': 'Industri',
      'TARGET_POSITION': 'Jabatan Target',
      'LOCATION': 'Lokasi',
      'BUSINESS_SERVICE': 'Layanan Bisnis',
      'KEYWORD': 'Kata Kunci',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'COMPANY': 'Baker Hughes',
      'INDUSTRY': 'Energy & Oilfield Services',
      'TARGET_POSITION': 'Training Manager / HR / HSE / Procurement',
      'LOCATION': 'Indonesia',
      'BUSINESS_SERVICE': 'Corporate Safety Training & Certification',
      'KEYWORD': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Find potential business contacts, stakeholders, and decision makers relevant to sales prospecting, training services, certification, consulting, and business solutions.

SEARCH INPUT:
- Company: {COMPANY}
- Industry: {INDUSTRY}
- Target Position: {TARGET_POSITION}
- Location: {LOCATION}
- Business Service: {BUSINESS_SERVICE}
- Keyword: {KEYWORD}
- Target Result Count: Up to {LIMIT} verified results

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Normalize obvious company typos and find individuals relevant to {COMPANY} and {TARGET_POSITION}.
3. Prioritize people associated with training, HR, HSE, operations, procurement, technical, or competency management.
4. Search using related job title variations in both English and the local language of {LOCATION}.
5. Identify potential business relevance based on publicly available information and prioritize current employment.
6. Do not assume every person is a decision maker; label uncertainty clearly.
7. Do not fabricate contact details; include publicly available business contact details only (otherwise write "Not publicly listed").
8. Include verifiable profile and source URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Name | Position | Company | Department | Business Relevance | Location | LinkedIn URL | Public Business Contact | Source URL
Always display full raw URLs as plain text (e.g., https://id.linkedin.com/in/username) instead of masked link labels like [LinkedIn](url) or [Source](url), so URLs can be copied directly.
If no verified results are found, state "No verified results found."''',
    bodyId: '''TUGAS:
Cari kontak bisnis potensial, pemangku kepentingan, dan pengambil keputusan yang relevan untuk prospek penjualan, layanan training, sertifikasi, konsultasi, atau solusi bisnis.

INPUT PENCARIAN:
- Perusahaan: {COMPANY}
- Industri: {INDUSTRY}
- Jabatan Target: {TARGET_POSITION}
- Lokasi: {LOCATION}
- Layanan Bisnis: {BUSINESS_SERVICE}
- Kata Kunci: {KEYWORD}
- Target Jumlah Hasil: Hingga {LIMIT} hasil terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Perbaiki typo nama perusahaan jika ada dan cari individu yang relevan dengan {COMPANY} serta {TARGET_POSITION}.
3. Prioritaskan posisi di bidang training, HR, HSE, operasi, procurement, teknis, atau manajemen kompetensi.
4. Cari variasi jabatan dalam Bahasa Inggris dan bahasa lokal di {LOCATION}.
5. Jelaskan relevansi bisnisnya berdasarkan informasi publik dan prioritaskan karyawan aktif.
6. Jangan berasumsi semua orang adalah pengambil keputusan; jelaskan jika masih perlu verifikasi.
7. Jangan mengarang kontak; cantumkan kontak bisnis publik hanya jika tersedia resmi (jika tidak, tulis "Not publicly listed").
8. Sertakan URL profil dan sumber yang dapat diverifikasi.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Name | Position | Company | Department | Business Relevance | Location | LinkedIn URL | Public Business Contact | Source URL
Selalu tampilkan URL lengkap sebagai teks biasa (contoh: https://id.linkedin.com/in/username), JANGAN gunakan label link bertopeng seperti [LinkedIn](url) atau [Source](url) agar URL bisa langsung di-copy.
Jika tidak ditemukan hasil terverifikasi, tulis "Tidak ada hasil terverifikasi."''',
  ),

  // 5. Company Discovery & Industry Mapping
  PromptTemplate(
    id: 'mod_5_company_discovery',
    title: '5. Company Discovery & Industry Mapping',
    titleId: '5. Pemetaan Perusahaan & Industri',
    category: 'Business & Company',
    categoryId: 'Bisnis & Perusahaan',
    fields: [
      'INDUSTRY',
      'LOCATION',
      'COMPANY_TYPE',
      'COMPANY_SIZE',
      'BUSINESS_SECTOR',
      'KEYWORD',
      'LIMIT',
    ],
    fieldLabels: {
      'INDUSTRY': 'Industry',
      'LOCATION': 'Location',
      'COMPANY_TYPE': 'Company Type',
      'COMPANY_SIZE': 'Company Size',
      'BUSINESS_SECTOR': 'Business Sector',
      'KEYWORD': 'Keyword',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'INDUSTRY': 'Industri',
      'LOCATION': 'Lokasi',
      'COMPANY_TYPE': 'Tipe Perusahaan',
      'COMPANY_SIZE': 'Skala Perusahaan',
      'BUSINESS_SECTOR': 'Sektor Bisnis',
      'KEYWORD': 'Kata Kunci',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'INDUSTRY': 'Oil & Gas / Energy',
      'LOCATION': 'Indonesia',
      'COMPANY_TYPE': 'Multinational / EPC / Contractor',
      'COMPANY_SIZE': '',
      'BUSINESS_SECTOR': 'Offshore & Drilling Services',
      'KEYWORD': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Discover companies matching the specified industry, location, business sector, and company characteristics.

SEARCH INPUT:
- Industry: {INDUSTRY}
- Location: {LOCATION}
- Company Type: {COMPANY_TYPE}
- Company Size: {COMPANY_SIZE}
- Business Sector: {BUSINESS_SECTOR}
- Keyword: {KEYWORD}
- Target Result Count: Up to {LIMIT} verified companies

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Discover companies operating in {INDUSTRY} and {LOCATION}, searching in both English and the local language.
3. Identify companies based on business activities, products, services, and sectors — include relevant companies even if their names do not contain the search keyword.
4. Prioritize official company websites and official LinkedIn company pages when available.
5. Provide a concise business description.
6. Do not fabricate company information, websites, or LinkedIn URLs.
7. Include original source URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Company | Industry | Business Description | Location | Business Sector | Website | LinkedIn Company Page | Source
If fewer verified results are found, return only what is verified and state "No additional verified results found."''',
    bodyId: '''TUGAS:
Temukan daftar perusahaan yang sesuai dengan industri, lokasi, sektor bisnis, dan karakteristik perusahaan target.

INPUT PENCARIAN:
- Industri: {INDUSTRY}
- Lokasi: {LOCATION}
- Tipe Perusahaan: {COMPANY_TYPE}
- Skala Perusahaan: {COMPANY_SIZE}
- Sektor Bisnis: {BUSINESS_SECTOR}
- Kata Kunci: {KEYWORD}
- Target Jumlah Hasil: Hingga {LIMIT} perusahaan terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Temukan perusahaan yang beroperasi di industri {INDUSTRY} dan wilayah {LOCATION} dalam Bahasa Inggris maupun bahasa lokal.
3. Identifikasi berdasarkan aktivitas bisnis, produk, layanan, dan sektor — sertakan perusahaan relevan meskipun namanya tidak mengandung kata kunci pencarian.
4. Prioritaskan website resmi perusahaan dan halaman LinkedIn resmi perusahaan.
5. Berikan deskripsi bisnis singkat.
6. Jangan mengarang informasi perusahaan, website, atau URL LinkedIn.
7. Sertakan URL sumber asli.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Company | Industry | Business Description | Location | Business Sector | Website | LinkedIn Company Page | Source
Selalu tampilkan URL lengkap sebagai teks biasa, bukan label link bertopeng seperti [Website](url) atau [Source](url), agar URL bisa langsung di-copy.
Jika hasil terverifikasi lebih sedikit dari target, tampilkan yang terverifikasi saja dan tulis "Tidak ada hasil terverifikasi tambahan."''',
  ),

  // 6. Supplier, Vendor & Service Provider Search
  PromptTemplate(
    id: 'mod_6_supplier_vendor',
    title: '6. Supplier, Vendor & Service Provider',
    titleId: '6. Cari Supplier, Vendor & Penyedia Jasa',
    category: 'Sourcing & Procurement',
    categoryId: 'Pengadaan & Vendor',
    fields: [
      'PRODUCT_SERVICE',
      'SPECIFICATION',
      'LOCATION',
      'SUPPLIER_TYPE',
      'BUDGET',
      'INDUSTRY',
      'KEYWORD',
      'LIMIT',
    ],
    fieldLabels: {
      'PRODUCT_SERVICE': 'Product / Service',
      'SPECIFICATION': 'Specification',
      'LOCATION': 'Location',
      'SUPPLIER_TYPE': 'Supplier Type',
      'BUDGET': 'Budget',
      'INDUSTRY': 'Industry',
      'KEYWORD': 'Keyword',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'PRODUCT_SERVICE': 'Produk / Jasa',
      'SPECIFICATION': 'Spesifikasi',
      'LOCATION': 'Lokasi',
      'SUPPLIER_TYPE': 'Tipe Supplier',
      'BUDGET': 'Anggaran / Budget',
      'INDUSTRY': 'Industri',
      'KEYWORD': 'Kata Kunci',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'PRODUCT_SERVICE': 'Safety Equipment & PPE',
      'SPECIFICATION': 'SNI / ANSI / EN Certified',
      'LOCATION': 'Jakarta / Indonesia',
      'SUPPLIER_TYPE': 'Distributor / Manufacturer',
      'BUDGET': '',
      'INDUSTRY': 'Oil & Gas',
      'KEYWORD': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Find suppliers, vendors, distributors, manufacturers, and service providers matching the user's sourcing requirements.

SEARCH INPUT:
- Product / Service: {PRODUCT_SERVICE}
- Specification: {SPECIFICATION}
- Location: {LOCATION}
- Supplier Type: {SUPPLIER_TYPE}
- Budget: {BUDGET}
- Industry: {INDUSTRY}
- Keyword: {KEYWORD}
- Target Result Count: Up to {LIMIT} verified vendors

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Find vendors or suppliers providing {PRODUCT_SERVICE} in {LOCATION} (search in English and the local language).
3. Identify manufacturers, distributors, suppliers, and service providers, prioritizing official websites and credible business directories.
4. Compare vendors based on product, service, specifications, and location.
5. Include prices and business contact details only if publicly available (otherwise write "Not publicly listed").
6. Do not fabricate vendor details, pricing, or contact information.
7. Include original source URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Vendor | Supplier Type | Product / Service | Specification | Price | Location | Website | Business Contact | Source
Always display full raw URLs as plain text instead of masked link labels like [Website](url) or [Source](url), so URLs can be copied directly.
If no verified results are found, state "No verified results found."''',
    bodyId: '''TUGAS:
Cari supplier, vendor, distributor, pabrikan, dan penyedia jasa yang sesuai dengan kebutuhan pengadaan.

INPUT PENCARIAN:
- Produk / Jasa: {PRODUCT_SERVICE}
- Spesifikasi: {SPECIFICATION}
- Lokasi: {LOCATION}
- Tipe Supplier: {SUPPLIER_TYPE}
- Anggaran: {BUDGET}
- Industri: {INDUSTRY}
- Kata Kunci: {KEYWORD}
- Target Jumlah Hasil: Hingga {LIMIT} vendor terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Cari vendor atau supplier penyedia {PRODUCT_SERVICE} di {LOCATION} (dalam Bahasa Inggris dan bahasa lokal).
3. Identifikasi pabrikan, distributor, supplier, atau penyedia jasa dengan prioritas website resmi dan direktori bisnis tepercaya.
4. Bandingkan vendor berdasarkan produk/jasa, spesifikasi, dan lokasi.
5. Cantumkan harga dan kontak bisnis hanya jika tersedia secara publik (jika tidak, tulis "Not publicly listed").
6. Jangan mengarang detail vendor, harga, atau kontak.
7. Sertakan URL sumber asli.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Vendor | Supplier Type | Product / Service | Specification | Price | Location | Website | Business Contact | Source
Selalu tampilkan URL lengkap sebagai teks biasa, bukan label link bertopeng seperti [Website](url) atau [Source](url), agar URL bisa langsung di-copy.
Jika tidak ditemukan hasil terverifikasi, tulis "Tidak ada hasil terverifikasi."''',
  ),

  // 7. Product & Equipment Search
  PromptTemplate(
    id: 'mod_7_product_equipment',
    title: '7. Product & Equipment Search',
    titleId: '7. Cari Produk & Peralatan',
    category: 'Sourcing & Procurement',
    categoryId: 'Pengadaan & Vendor',
    fields: [
      'PRODUCT_NAME',
      'PRODUCT_CATEGORY',
      'SPECIFICATION',
      'BRAND',
      'BUDGET',
      'LOCATION',
      'PURPOSE',
      'LIMIT',
    ],
    fieldLabels: {
      'PRODUCT_NAME': 'Product Name',
      'PRODUCT_CATEGORY': 'Product Category',
      'SPECIFICATION': 'Specification',
      'BRAND': 'Brand',
      'BUDGET': 'Budget',
      'LOCATION': 'Location',
      'PURPOSE': 'Purpose',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'PRODUCT_NAME': 'Nama Produk',
      'PRODUCT_CATEGORY': 'Kategori Produk',
      'SPECIFICATION': 'Spesifikasi',
      'BRAND': 'Merek',
      'BUDGET': 'Anggaran / Budget',
      'LOCATION': 'Lokasi',
      'PURPOSE': 'Kegunaan',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'PRODUCT_NAME': 'Multi Gas Detector',
      'PRODUCT_CATEGORY': 'HSE / Safety Instrument',
      'SPECIFICATION': '4-Gas (O2, LEL, CO, H2S), ATEX',
      'BRAND': '',
      'BUDGET': '',
      'LOCATION': 'Indonesia',
      'PURPOSE': 'Confined Space Entry',
      'LIMIT': '100',
    },
    body: '''TASK:
Find and compare products or equipment based on the user's product requirements, technical specifications, and budget.

SEARCH INPUT:
- Product Name: {PRODUCT_NAME}
- Product Category: {PRODUCT_CATEGORY}
- Specification: {SPECIFICATION}
- Brand: {BRAND}
- Budget: {BUDGET}
- Location: {LOCATION}
- Purpose: {PURPOSE}
- Target Result Count: Up to {LIMIT} verified products

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Find products matching the requirements and compare across brands and models.
3. Prioritize official product specifications and clearly distinguish official specifications from seller descriptions.
4. Identify available prices when publicly listed and identify sellers, merchants, or distributors in {LOCATION}.
5. Suggest relevant alternative products when helpful.
6. Do not fabricate prices, specifications, or availability.
7. Include product links and source URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Product | Brand | Model | Specification | Price | Merchant | Location | Product Link | Alternative | Source
Always display full raw URLs as plain text instead of masked link labels like [Website](url) or [Source](url), so URLs can be copied directly.
If no verified results are found, state "No verified results found."''',
    bodyId: '''TUGAS:
Cari dan bandingkan produk atau peralatan berdasarkan kebutuhan, spesifikasi teknis, dan anggaran.

INPUT PENCARIAN:
- Nama Produk: {PRODUCT_NAME}
- Kategori Produk: {PRODUCT_CATEGORY}
- Spesifikasi: {SPECIFICATION}
- Merek: {BRAND}
- Anggaran: {BUDGET}
- Lokasi: {LOCATION}
- Kegunaan: {PURPOSE}
- Target Jumlah Hasil: Hingga {LIMIT} produk terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Cari produk yang sesuai dan bandingkan antar merek serta model.
3. Prioritaskan spesifikasi resmi pabrikan dan bedakan dengan deskripsi penjual.
4. Cantumkan harga jika tertera secara publik serta penjual/distributor di {LOCATION}.
5. Sarankan produk alternatif yang relevan jika membantu.
6. Jangan mengarang harga, spesifikasi, atau ketersediaan barang.
7. Sertakan link produk dan URL sumber asli.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Product | Brand | Model | Specification | Price | Merchant | Location | Product Link | Alternative | Source
Selalu tampilkan URL lengkap sebagai teks biasa, bukan label link bertopeng seperti [Website](url) atau [Source](url), agar URL bisa langsung di-copy.
Jika tidak ditemukan hasil terverifikasi, tulis "Tidak ada hasil terverifikasi."''',
  ),

  // 8. Hotel, Venue & Event Location Search
  PromptTemplate(
    id: 'mod_8_hotel_venue',
    title: '8. Hotel, Venue & Event Location',
    titleId: '8. Cari Hotel, Venue & Lokasi Acara',
    category: 'Events & Training',
    categoryId: 'Acara & Pelatihan',
    fields: [
      'LOCATION',
      'EVENT_TYPE',
      'PARTICIPANTS',
      'DATE',
      'BUDGET',
      'ACCOMMODATION',
      'FACILITIES',
      'LIMIT',
    ],
    fieldLabels: {
      'LOCATION': 'Location',
      'EVENT_TYPE': 'Event Type',
      'PARTICIPANTS': 'Participants',
      'DATE': 'Date',
      'BUDGET': 'Budget',
      'ACCOMMODATION': 'Accommodation',
      'FACILITIES': 'Facilities',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'LOCATION': 'Lokasi',
      'EVENT_TYPE': 'Jenis Acara',
      'PARTICIPANTS': 'Jumlah Peserta',
      'DATE': 'Tanggal',
      'BUDGET': 'Anggaran / Budget',
      'ACCOMMODATION': 'Akomodasi / Kamar',
      'FACILITIES': 'Fasilitas',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'LOCATION': 'Jakarta Selatan / Balikpapan',
      'EVENT_TYPE': 'Corporate Safety Training / Workshop',
      'PARTICIPANTS': '25-30 pax',
      'DATE': '',
      'BUDGET': '',
      'ACCOMMODATION': 'Yes (Twin / Single)',
      'FACILITIES': 'Meeting room, projector, Wi-Fi, coffee break',
      'LIMIT': '100',
    },
    body: '''TASK:
Find hotels, meeting rooms, training venues, and event locations matching the event requirements.

SEARCH INPUT:
- Location: {LOCATION}
- Event Type: {EVENT_TYPE}
- Participants: {PARTICIPANTS}
- Date: {DATE}
- Budget: {BUDGET}
- Accommodation: {ACCOMMODATION}
- Facilities: {FACILITIES}
- Target Result Count: Up to {LIMIT} verified venues

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Find hotels and venues suitable for {EVENT_TYPE} in {LOCATION} (search in English and the local language).
3. Match venue capacity with {PARTICIPANTS} and search for meeting, training, or event packages.
4. Identify relevant facilities and include prices only if publicly available (otherwise write "Request Quote").
5. Identify official websites and reservation/business contacts.
6. Do not fabricate capacity, package prices, or availability.
7. Include original source URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Hotel / Venue | Location | Capacity | Package | Price | Facilities | Accommodation | Website | Contact | Source
Always display full raw URLs as plain text instead of masked link labels like [Website](url) or [Source](url), so URLs can be copied directly.
If no verified results are found, state "No verified results found."''',
    bodyId: '''TUGAS:
Cari hotel, ruang rapat, tempat pelatihan, dan lokasi acara yang sesuai dengan kebutuhan acara.

INPUT PENCARIAN:
- Lokasi: {LOCATION}
- Jenis Acara: {EVENT_TYPE}
- Jumlah Peserta: {PARTICIPANTS}
- Tanggal: {DATE}
- Anggaran: {BUDGET}
- Akomodasi: {ACCOMMODATION}
- Fasilitas: {FACILITIES}
- Target Jumlah Hasil: Hingga {LIMIT} lokasi terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Cari hotel dan venue yang cocok untuk {EVENT_TYPE} di {LOCATION} (dalam Bahasa Inggris dan bahasa lokal).
3. Sesuaikan kapasitas ruangan dengan {PARTICIPANTS} dan cari paket meeting/training/event.
4. Identifikasi fasilitas yang tersedia dan cantumkan harga hanya jika tertera secara publik (jika tidak, tulis "Request Quote").
5. Cantumkan website resmi dan kontak reservasi/bisnis.
6. Jangan mengarang kapasitas, harga paket, atau ketersediaan.
7. Sertakan URL sumber asli.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Hotel / Venue | Location | Capacity | Package | Price | Facilities | Accommodation | Website | Contact | Source
Selalu tampilkan URL lengkap sebagai teks biasa, bukan label link bertopeng seperti [Website](url) atau [Source](url), agar URL bisa langsung di-copy.
Jika tidak ditemukan hasil terverifikasi, tulis "Tidak ada hasil terverifikasi."''',
  ),

  // 9. Training, Certification & Regulation Search
  PromptTemplate(
    id: 'mod_9_training_certification',
    title: '9. Training, Certification & Regulation',
    titleId: '9. Cari Training, Sertifikasi & Regulasi',
    category: 'Events & Training',
    categoryId: 'Acara & Pelatihan',
    fields: [
      'TRAINING_CERTIFICATION',
      'INDUSTRY',
      'LOCATION',
      'CERTIFICATION_BODY',
      'REGULATION_STANDARD',
      'KEYWORD',
      'LIMIT',
    ],
    fieldLabels: {
      'TRAINING_CERTIFICATION': 'Training / Certification',
      'INDUSTRY': 'Industry',
      'LOCATION': 'Location',
      'CERTIFICATION_BODY': 'Certification Body',
      'REGULATION_STANDARD': 'Regulation / Standard',
      'KEYWORD': 'Keyword',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'TRAINING_CERTIFICATION': 'Training / Sertifikasi',
      'INDUSTRY': 'Industri',
      'LOCATION': 'Lokasi',
      'CERTIFICATION_BODY': 'Lembaga Sertifikasi',
      'REGULATION_STANDARD': 'Regulasi / Standar',
      'KEYWORD': 'Kata Kunci',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'TRAINING_CERTIFICATION': 'Ahli K3 Umum / Migas',
      'INDUSTRY': 'Oil & Gas / Construction',
      'LOCATION': 'Indonesia',
      'CERTIFICATION_BODY': 'Kemnaker / BNSP / OPITO',
      'REGULATION_STANDARD': '',
      'KEYWORD': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Find training programs, certification schemes, training providers, certification bodies, qualifications, and relevant regulations.

SEARCH INPUT:
- Training / Certification: {TRAINING_CERTIFICATION}
- Industry: {INDUSTRY}
- Location: {LOCATION}
- Certification Body: {CERTIFICATION_BODY}
- Regulation / Standard: {REGULATION_STANDARD}
- Keyword: {KEYWORD}
- Target Result Count: Up to {LIMIT} verified programs

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Find training or certification programs matching {TRAINING_CERTIFICATION} in {LOCATION} (search in English and the local language).
3. Identify official training providers, certification bodies, schemes, and qualifications.
4. Find requirements, duration, schedules, and prices if publicly available (otherwise write "Not publicly listed").
5. Identify relevant regulations and standards, prioritizing official regulators, certification bodies, and accredited providers.
6. Distinguish training certificates from competency certifications and formal qualifications.
7. Do not fabricate schedules, prices, or certification requirements.
8. Include original source URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Training | Provider | Certification Body | Scheme | Requirements | Duration | Schedule | Price | Regulation / Standard | Website | Source
Always display full raw URLs as plain text instead of masked link labels like [Website](url) or [Source](url), so URLs can be copied directly.
If no verified results are found, state "No verified results found."''',
    bodyId: '''TUGAS:
Cari program pelatihan, skema sertifikasi, penyedia training (PJK3/LPK), lembaga sertifikasi, kualifikasi, dan regulasi terkait.

INPUT PENCARIAN:
- Training / Sertifikasi: {TRAINING_CERTIFICATION}
- Industri: {INDUSTRY}
- Lokasi: {LOCATION}
- Lembaga Sertifikasi: {CERTIFICATION_BODY}
- Regulasi / Standar: {REGULATION_STANDARD}
- Kata Kunci: {KEYWORD}
- Target Jumlah Hasil: Hingga {LIMIT} program terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Cari program training atau sertifikasi yang sesuai dengan {TRAINING_CERTIFICATION} di {LOCATION} (dalam Bahasa Inggris dan bahasa lokal).
3. Identifikasi penyedia training resmi, lembaga sertifikasi, skema, dan kualifikasinya.
4. Cantumkan syarat, durasi, jadwal, dan harga jika tersedia secara publik (jika tidak, tulis "Not publicly listed").
5. Identifikasi regulasi dan standar yang berlaku dengan memprioritaskan regulator resmi, lembaga sertifikasi, dan penyedia terakreditasi.
6. Bedakan antara sertifikat pelatihan biasa, sertifikasi kompetensi, dan kualifikasi formal.
7. Jangan mengarang jadwal, harga, atau syarat sertifikasi.
8. Sertakan URL sumber asli.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Training | Provider | Certification Body | Scheme | Requirements | Duration | Schedule | Price | Regulation / Standard | Website | Source
Selalu tampilkan URL lengkap sebagai teks biasa, bukan label link bertopeng seperti [Website](url) atau [Source](url), agar URL bisa langsung di-copy.
Jika tidak ditemukan hasil terverifikasi, tulis "Tidak ada hasil terverifikasi."''',
  ),

  // 10. Business Opportunity, Tender & Project Search
  PromptTemplate(
    id: 'mod_10_tender_opportunity',
    title: '10. Business Opportunity & Tender',
    titleId: '10. Peluang Bisnis, Tender & Proyek',
    category: 'Business & Company',
    categoryId: 'Bisnis & Perusahaan',
    fields: [
      'INDUSTRY',
      'OPPORTUNITY_TYPE',
      'LOCATION',
      'KEYWORD',
      'DATE_RANGE',
      'TARGET_COMPANY',
      'LIMIT',
    ],
    fieldLabels: {
      'INDUSTRY': 'Industry',
      'OPPORTUNITY_TYPE': 'Opportunity Type',
      'LOCATION': 'Location',
      'KEYWORD': 'Keyword',
      'DATE_RANGE': 'Date Range',
      'TARGET_COMPANY': 'Target Company',
      'LIMIT': 'Result Limit',
    },
    fieldLabelsId: {
      'INDUSTRY': 'Industri',
      'OPPORTUNITY_TYPE': 'Jenis Peluang',
      'LOCATION': 'Lokasi',
      'KEYWORD': 'Kata Kunci',
      'DATE_RANGE': 'Rentang Waktu',
      'TARGET_COMPANY': 'Perusahaan Target',
      'LIMIT': 'Batas Hasil',
    },
    defaultValues: {
      'INDUSTRY': 'Oil & Gas / Energy / Training',
      'OPPORTUNITY_TYPE': 'Tender / RFP / Vendor Registration',
      'LOCATION': 'Indonesia',
      'KEYWORD': 'Safety Training OR HSE',
      'DATE_RANGE': '2026',
      'TARGET_COMPANY': '',
      'LIMIT': '100',
    },
    body: '''TASK:
Find business opportunities, tenders, projects, procurement announcements, RFPs, RFQs, training contracts, and vendor registration opportunities.

SEARCH INPUT:
- Industry: {INDUSTRY}
- Opportunity Type: {OPPORTUNITY_TYPE}
- Location: {LOCATION}
- Keyword: {KEYWORD}
- Date Range: {DATE_RANGE}
- Target Company: {TARGET_COMPANY}
- Target Result Count: Up to {LIMIT} verified opportunities

INSTRUCTIONS:
1. If any SEARCH INPUT field is empty or marked "Any", ignore that constraint rather than treating it as a literal keyword.
2. Find tenders, RFPs, RFQs, procurement announcements, projects, contracts, and vendor registration portals in {LOCATION} (search in English and the local language).
3. Prioritize active opportunities when status is verifiable, and clearly distinguish Active, Expired, and Unverified opportunities.
4. Identify deadlines, requirements, and the issuing company or organization when publicly available.
5. Prioritize official tender portals and company procurement sources.
6. Do not fabricate deadlines, budgets, statuses, or requirements.
7. Include official links and original source URLs.

OUTPUT FORMAT:
Return results strictly as a Markdown table with these exact columns:
No | Opportunity | Company | Type | Industry | Location | Status | Deadline | Requirements | Official Link | Source
Always display full raw URLs as plain text instead of masked link labels like [Website](url) or [Source](url), so URLs can be copied directly.
If no verified results are found, state "No verified results found."''',
    bodyId: '''TUGAS:
Cari peluang bisnis, tender, proyek, pengumuman pengadaan, RFP, RFQ, kontrak pelatihan, dan peluang registrasi vendor.

INPUT PENCARIAN:
- Industri: {INDUSTRY}
- Jenis Peluang: {OPPORTUNITY_TYPE}
- Lokasi: {LOCATION}
- Kata Kunci: {KEYWORD}
- Rentang Waktu: {DATE_RANGE}
- Perusahaan Target: {TARGET_COMPANY}
- Target Jumlah Hasil: Hingga {LIMIT} peluang terverifikasi

INSTRUKSI:
1. Jika ada kolom INPUT PENCARIAN yang kosong atau bertuliskan "Any", abaikan filter tersebut.
2. Cari tender, RFP, RFQ, pengumuman pengadaan, proyek, kontrak, dan portal registrasi vendor di {LOCATION} (dalam Bahasa Inggris dan bahasa lokal).
3. Prioritaskan peluang yang masih aktif jika statusnya bisa diverifikasi, serta bedakan dengan jelas antara Active, Expired, dan Unverified.
4. Cantumkan tenggat waktu (deadline), persyaratan, dan perusahaan/instansi penyelenggara jika tersedia secara publik.
5. Prioritaskan portal tender resmi dan sumber pengadaan resmi perusahaan.
6. Jangan mengarang deadline, anggaran, status, atau persyaratan.
7. Sertakan link resmi dan URL sumber asli.

FORMAT OUTPUT:
Tampilkan hasil wajib dalam bentuk tabel Markdown dengan kolom persis berikut:
No | Opportunity | Company | Type | Industry | Location | Status | Deadline | Requirements | Official Link | Source
Selalu tampilkan URL lengkap sebagai teks biasa, bukan label link bertopeng seperti [Website](url) atau [Source](url), agar URL bisa langsung di-copy.
Jika tidak ditemukan hasil terverifikasi, tulis "Tidak ada hasil terverifikasi."''',
  ),
];
