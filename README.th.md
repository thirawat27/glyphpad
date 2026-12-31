# glyphpad

ทำโปรแกรมหน้าจอตัวอักษรด้วยคำสั่ง BASIC ธรรมดาของ [QBNex](https://github.com/thirawat27/QBNex)
มีเมนู ปุ่ม ช่องกรอก ช่องแก้ไขข้อความ รายการ รายการแบบต้นไม้ ตาราง ปฏิทิน กราฟ กล่องข้อความ และแถบสถานะ
ใช้ได้ทั้งแป้นพิมพ์และเมาส์ หน้าจอขนาด 80 x 25 ตัวอักษร สีแบบ QBasic เขียนด้วยภาษา QBNex ล้วน
ไม่มีไลบรารีเนทีฟของตัวเอง ใช้ได้เหมือนกันบน Windows, Linux และ macOS ชื่อเดือนและวันภาษาไทย ปี พ.ศ. และการเรียงคำไทย
ใช้จาก [siamtext](https://github.com/thirawat27/siamtext) ซึ่ง qbit ติดตั้งให้พร้อมกัน
ส่วนที่โปรแกรมเล็กๆ ไม่ต้องใช้แยกไว้เป็น[โมดูลเสริม](#โมดูล)

[English](README.md)

```basic
'$IMPORT:'glyphpad'

Pad "Hello"
DO WHILE PadOpen
    who$ = PadInput("Name", who$, 24)
    IF PadButton("Greet") THEN PadMessage "Hello", "Hello, " + who$ + "!"
    IF PadKey("Esc") THEN PadClose
LOOP
SYSTEM
```

ครบทั้งโปรแกรมแล้ว ลูปทำงานทุกเฟรมและบอกว่าบนหน้าจอมีอะไรบ้าง วิดเจ็ตคืนค่าของมันกลับมา
จะเปลี่ยนหรือไม่ก็ตาม ไม่มีอีเวนต์ ไม่มีแฮนเดิล ไม่ต้องตั้งค่าอะไรก่อน

```text
                                     Contacts
  File  View  Help
 +- People ---------------+ +- Details --------------------------------------+
 |  Ann Lee               | | Name: [Ann Lee                       ]         |
 |  Bo Chan               | | Phone: [081-234-5678                  ]        |
 |  Chai Dee              | |                                                |
 |                        | +------------------------------------------------+
 |                        | +- All ------------------------------------------+
 |                        | |  Name                          Phone           |
 |                        | |  Ann Lee                       081-234-5678    |
 |                        | |  Bo Chan                       02-123-4567     |
```

(จาก [examples/contacts.bas](examples/contacts.bas) ตรงนี้วาดเส้นด้วย ASCII ส่วนบนหน้าจอจริงเป็นเส้นกรอบของ code page 437)

## ติดตั้ง

```sh
qbit install glyphpad          # จากทะเบียนกลาง
qbit install ./glyphpad        # หรือจากสำเนาของ repo นี้
```

## Showcase

<table align="center">
  <tr>
    <td width="50%" align="center"><a href="docs/images/contacts.png"><img src="docs/images/contacts.png" width="100%" alt="The contact book"></a><br><b><a href="examples/contacts.bas">contacts</a></b><br>แถบเมนู รายการ ช่องกรอก และตาราง</td>
    <td width="50%" align="center"><a href="docs/images/ask.png"><img src="docs/images/ask.png" width="100%" alt="A question before a contact is deleted"></a><br><b><a href="examples/contacts.bas">contacts: a question</a></b><br>ถามก่อนลบรายชื่อ</td>
  </tr>
  <tr>
    <td width="50%" align="center"><a href="docs/images/setup.png"><img src="docs/images/setup.png" width="100%" alt="Choices of the setup program"></a><br><b><a href="examples/setup.bas">setup</a></b><br>ตัวเลือก ช่องติ๊ก และช่องกรอก</td>
    <td width="50%" align="center"><a href="docs/images/install.png"><img src="docs/images/install.png" width="100%" alt="Progress bars"></a><br><b><a href="examples/setup.bas">setup: progress</a></b><br>แถบที่ค่อย ๆ เต็ม และแถบที่กำลังทำงาน</td>
  </tr>
</table>

## ตัวอย่าง

| | |
|---|---|
| [hello](examples/hello.bas) | ช่องกรอก ปุ่ม กล่องข้อความ และแถบสถานะ |
| [contacts](examples/contacts.bas) | แถบเมนู รายการ ช่องกรอก ตาราง คำถาม และธีมสี เก็บรายชื่อด้วย [tuplewood](https://github.com/thirawat27/tuplewood) ในไฟล์ `contacts.db` |
| [setup](examples/setup.bas) | ตัวเลือก ช่องติ๊ก และแถบความคืบหน้าทั้งแบบเต็มขึ้นเรื่อยๆ และแบบกำลังทำงาน |
| [budget](examples/budget.bas) | งบประมาณในบ้าน: ตาราง กล่องกรอกที่ตรวจข้อมูล วงเงินพร้อมแถบความคืบหน้า และกราฟแยกประเภท |
| [gallery](examples/gallery.bas) | วิดเจ็ตที่เหลือทั้งหมดในสี่หน้า ทั้งฟอร์มที่ตรวจข้อมูล รายการ กราฟ และช่องแก้ไขข้อความ |

```sh
qb run examples/gallery.bas
qbit install tuplewood         # contacts ต้องใช้แพ็กเกจนี้
qb run examples/contacts.bas
```

## โมดูล

โปรแกรมทั่วไปใช้แค่ `'$IMPORT:'glyphpad'` ก็พอ ส่วนที่เหลือแยกเป็นโมดูลเสริม โปรแกรมเล็กจึงยังคอมไพล์ได้เร็ว
แต่ละโมดูลเรียก glyphpad ให้เอง

| | |
|---|---|
| `glyphpad_inputs` | `PadNumber`, `PadSlider`, `PadDate`, `PadCombo`, `PadSelect`, `PadSwitch`, `PadTabs`, `PadSection`, `PadContext` |
| `glyphpad_edit` | `PadEdit` |
| `glyphpad_layout` | `PadColumns`, `PadColumn`, `PadArea`, `PadSplit` |
| `glyphpad_data` | `PadTree`, `PadChecklist`, `PadGrid`, `PadLog`, `PadGauge`, `PadSpark`, `PadBars`, `PadBig` |
| `glyphpad_sort` | `PadSort` อย่างเดียว ซึ่ง glyphpad_data เรียกให้อยู่แล้ว |
| `glyphpad_forms` | `PadDialog`, `PadAskText`, `PadNeed`, `PadValid`, `PadShowErrors`, `PadSteps`, `PadWizard`, `PadPalette`, `PadKeyHelp` |
| `glyphpad_files` | `PadAskFile`, `PadAskFolder` |
| `glyphpad_thai` | `PadThai` ตัดบรรทัดข้อความไทยยาวๆ ให้ตรงคำ |

## วิดเจ็ต

| | |
|---|---|
| `IF PadButton("Save") THEN` | `< Save >` เป็น -1 เมื่อคลิก หรือกด Enter หรือ Space ตอนที่ปุ่มได้โฟกัส |
| `ok = PadCheck("Agree", ok)` | `[X] Agree` ได้ -1 หรือ 0 |
| `size = PadRadio("Large", size, 2)` | `( ) Large` เลือกได้หนึ่งจากหลายตัว แต่ละตัวมีหมายเลขของตัวเอง |
| `s$ = PadInput("Name", s$, [width])` | ช่องกรอกหนึ่งบรรทัด ใช้ Backspace, Del, ลูกศรซ้ายขวา, Home, End ได้ |
| `i = PadList(items$(), count, i, [height], [width])` | ลำดับของรายการที่เลือก หรือ -1 |
| `row = PadTable("Name\|Price:8>", cells$(), count, row, [height], [width])` | `:8` คือความกว้าง `>` คือชิดขวา |
| `PadProgress fraction, [width]` | แถบตั้งแต่ 0 ถึง 1 ถ้าน้อยกว่า 0 จะเป็นแบบกำลังทำงาน |
| `pick$ = PadMenu("File:New,Open,-,Quit\|Help:About")` | ได้ `"File:Open"` เมื่อเลือกบรรทัดนั้น |
| `PadPassword`, `PadSpinner`, `PadParagraph`, `PadRule` | รหัสผ่าน เครื่องหมายกำลังทำงาน ข้อความยาวที่ตัดบรรทัดให้ และเส้นคั่น |
| `PadLabel`, `PadHeading`, `PadText row, col, text$, [fg], [bg]` | ข้อความ |
| `PadStatus "F1 Help\|Esc Quit"` | บรรทัดล่างสุดของหน้าจอ |
| `PadNumber`, `PadSlider`, `PadDate`, `PadCombo`, `PadSelect` | ตัวเลข แถบเลื่อนค่า ปฏิทิน ช่องกรอกที่มีตัวเลือกให้ และรายการแบบเลื่อนลง |
| `memo$ = PadEdit("Memo", memo$, 8)` | ข้อความหลายบรรทัด เลือกข้อความ ใช้คลิปบอร์ด และย้อนการแก้ไขได้ |
| `PadSwitch`, `PadTabs`, `PadSection` | สวิตช์เปิดปิด แท็บ และส่วนที่พับเก็บได้ |
| `PadTree`, `PadChecklist`, `PadGrid`, `PadLog` | รายการแบบต้นไม้ รายการที่ติ๊กได้ ตารางที่เรียงและเลือกหลายแถวได้ และบันทึกที่เลื่อนตามบรรทัดล่าสุด |
| `PadGauge`, `PadSpark`, `PadBars`, `PadBig` | มาตรวัดและกราฟที่วาดด้วยตัวอักษร และตัวอักษรขนาดใหญ่ |

ข้อมูลของวิดเจ็ตที่เพิ่งวาด: `PadChanged`, `PadEntered` (กด Enter หรือคลิกแถวในรายการซ้ำ),
`PadFocused` และ `PadFocus` สำหรับย้ายโฟกัสมาที่วิดเจ็ตนั้น

Tab กับ Shift+Tab ย้ายไปมาระหว่างวิดเจ็ต ลูกศรขึ้นลงก็ใช้ได้ถ้ารายการไม่ได้ใช้ปุ่มนั้นอยู่ Space กับ Enter
ใช้กดปุ่ม F10 หรือ Alt เปิดเมนู เมาส์คลิกได้ และลูกกลิ้งใช้เลื่อนรายการกับตาราง

## กล่องข้อความ

```basic
PadMessage "Done", "The file is saved."
IF PadAsk("Delete", "Delete this file?", "Delete|Cancel") = 1 THEN KILL f$
```

`PadAsk` คืนหมายเลขของปุ่มที่เลือก (เริ่มจาก 1) หรือ 0 ถ้ากด Esc ลูกศรซ้ายขวากับ Tab ใช้ย้ายไปมาระหว่างปุ่ม
กดตัวอักษรแรกของปุ่มคือเลือกปุ่มนั้นทันที แต่ถ้ามีหลายปุ่มขึ้นต้นเหมือนกันจะย้ายไปปุ่มถัดไปที่ขึ้นต้นด้วยตัวนั้น
ทั้งสองคำสั่งรอจนได้คำตอบ แล้วคืนหน้าจอให้เหมือนเดิม

```basic
'$IMPORT:'glyphpad_files'                        ' เรียก glyphpad_forms ให้ด้วย
f$ = PadAskFile("Open", "", "*.txt;*.md")       ' เลือกไฟล์จากโฟลเดอร์
who$ = PadAskText("Rename", "The new name:", who$)
PadToast "Saved", 3, "good"                      ' ขึ้นที่มุมจอ โปรแกรมทำงานต่อไป
PadDialog "Settings", 50, 12                     ' กล่องที่ใส่วิดเจ็ตเองได้
DO WHILE PadDialogOpen
    IF PadButton("Close") THEN PadDialogClose
LOOP
```

## การจัดวาง

วิดเจ็ตเรียงลงมาทีละแถวตั้งแต่แถวที่ 3 (แถว 1 กับ 2 เป็นชื่อโปรแกรมกับแถบเมนู)

```basic
PadSameLine                         ' ตัวถัดไปวางข้างตัวที่แล้ว
PadAt 5, 40                         ' ตัวถัดไปวางที่แถว 5 คอลัมน์ 40
PadSkip                             ' เว้นหนึ่งบรรทัด
PadBox "Details", 3, 30, 48, 10     ' กรอบ วิดเจ็ตที่ตามมาจะอยู่ในกรอบจนถึง PadBoxEnd

'$IMPORT:'glyphpad_layout'
PadColumns "30%|*"                  ' แบ่งคอลัมน์ คั่นด้วย PadColumn ปิดด้วย PadColumnsEnd
PadArea "list", 10                  ' สิบแถวที่เลื่อนได้ จนถึง PadAreaEnd
```

## ฟอร์มและคำสั่ง

```basic
'$IMPORT:'glyphpad_forms'
mail$ = PadInput("Mail", mail$): PadNeed INSTR(mail$, "@") > 0, "This is no address"
IF PadButton("Send") THEN IF PadValid THEN PadClose ELSE PadShowErrors
IF PadShortcut("Ctrl+S", "Save") THEN PadToast "Saved"
IF PadShortcut("Ctrl+P", "Commands") THEN c$ = PadPalette
PadHelpLine                         ' บรรทัดล่างสุดแสดงปุ่มลัดให้
```

## ปุ่มและสี

```basic
IF PadKey("F1") THEN ...            ' หรือ Esc, Enter, Del, PgUp, Up, ตัวอักษร, Ctrl+S ...
PadTheme "dark"                     ' blue (ค่าเริ่มต้น), dark, light, green, mono, amber ...
PadStyle "text:yellow,back:red"      ' สีของวิดเจ็ตที่ตามมา จนถึง PadStyle ""
PadLanguage "th"                    ' ปุ่มและชื่อเดือนเป็นภาษาไทย ใช้ปี พ.ศ.
PadColor "accent", 12               ' เปลี่ยนสีเดียวในธีม
Pad "Wide", 80, 50                  ' 80 x 25 (ค่าเริ่มต้น), 80 x 43, 80 x 50 หรือ 40 x 25
```

`PadKey` เป็น -1 ก็ต่อเมื่อไม่มีวิดเจ็ตไหนใช้ปุ่มนั้นในเฟรมนั้น

## ทำไมใช้หน้าต่างโหมดตัวอักษร

glyphpad วาดบน `SCREEN 0` ของ QBNex ซึ่งเป็นหน้าจอตัวอักษร 80 x 25 แบบ QBasic ในหน้าต่างของตัวเอง
จึงเหมือนกันทุกระบบทั้ง Windows, Linux และ macOS มีครบ 16 สี เส้นกรอบของ code page 437 และเมาส์
แถมรันแบบไม่เปิดหน้าต่างได้ เทสต์ใน `tests/cases` จึงรันแบบ headless ส่งปุ่มกับคลิกตามสคริปต์
แล้วอ่านหน้าจอกลับด้วย `PadScreenText` ส่วนเทอร์มินัลจริงจะต่างกันไปตามระบบและโปรแกรมเทอร์มินัล

ข้อความเป็น UTF-8 จึงแสดงและพิมพ์ภาษาไทยและภาษาอื่นได้ ตัวอักษรที่ไม่มีใน code page 437 จะวาดด้วยฟอนต์ของระบบ
ใช้ที่ตัวละหนึ่งช่อง ถ้าเป็นตัวกว้างใช้สองช่อง ส่วนสระและวรรณยุกต์ไทยอยู่บนหรือใต้พยัญชนะในช่องเดียวกัน
บน Linux ต้องมีฟอนต์ที่รองรับ เช่น `fonts-thai-tlwg` ข้อความที่ไม่ใช่ UTF-8 ที่ถูกต้องจะถือเป็น code page 437
เหมือนในโปรแกรมเดิม

## ข้อจำกัด

- หน้าจอกว้าง 80 หรือ 40 ตัวอักษร สูง 25, 43 หรือ 50 แถว หนึ่งโปรแกรมมีหน้าจอเดียว
- ในหนึ่งเฟรม ชื่อหนึ่งใช้กับช่องกรอก รายการ หรือตารางได้ตัวเดียว ถ้าชื่อซ้ำกันให้ใช้ `PadId`
  ตำแหน่งเคอร์เซอร์และการเลื่อนจำไว้ให้ 200 วิดเจ็ตล่าสุด
- `PadList` กับ `PadTable` เลือกได้ใน 32,767 แถวแรก แสดงได้มากกว่านั้น
- `PadEdit` ย้อนได้ 100 ขั้น ข้อความยาวจะย้อนได้น้อยลง และไม่ตัดบรรทัดให้
- ตัวอักษรที่ไม่มีใน code page 437 ต้องโหลดฟอนต์ ใช้หน่วยความจำราว 50 MB
- เฟรมที่เหมือนเฟรมก่อนหน้าจะไม่ส่งไปที่หน้าต่างซ้ำ โปรแกรมที่รอปุ่มอยู่จึงใช้หน่วยประมวลผลน้อย

## การทดสอบ

`tests/cases` มีโปรแกรมที่ขับด้วยสคริปต์อินพุต (`.input`) และผลลัพธ์ที่ต้องพิมพ์ออกมา (`.out`)
CI รันด้วย conformance runner ของ QBNex บน Windows, Linux และ macOS

```sh
cargo run --release -p qbnex-conformance -- --qb ./qb --cases ../glyphpad/tests/cases
```

`PadScreenText(row, -1)` คืนข้อความของแถวนั้นโดยแปลงเส้นกรอบเป็น ASCII ใช้ทดสอบโปรแกรมของคุณเองได้

ทุกคำสั่งและฟังก์ชันอยู่ใน [docs/reference.md](docs/reference.md)

## สัญญาอนุญาต

MIT
