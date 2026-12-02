# Terraform Day 1: ShopLab Foundation

เอกสารนี้อธิบายลำดับการทำงานของแล็บ Terraform บน Azure ตั้งแต่เตรียมระบบ สร้างเว็บเซิร์ฟเวอร์ ไปจนถึงลบทรัพยากรหลังจบแล็บ

## ภาพรวม

```mermaid
flowchart TD
    A[เตรียมเครื่องมือและเข้าสู่ระบบ Azure] --> B[ตั้งค่า Provider และ Remote State]
    B --> C[เขียน Network และ Web VM]
    C --> D[ตรวจรูปแบบและความถูกต้อง]
    D --> E[ดู Terraform Plan]
    E --> F[ยืนยันและ Apply]
    F --> G[ตรวจ URL และ Plan ซ้ำ]
    G --> H[Destroy และตรวจทรัพยากรคงเหลือ]
    C -. Part C .-> I[ปรับเป็น Module และตรวจ Validation]
    I --> D
```

## สถานะปัจจุบัน

โค้ด Day 1 ยังเป็นแบบฝึกหัดที่ไม่สมบูรณ์: `main.tf` และ `outputs.tf` ยังมี TODO สำหรับเครือข่าย VM ตารางปิดเครื่อง และ outputs ส่วน Part C ยังต้องเพิ่ม validation และปรับโครงสร้างเป็น modules ตามแบบทดสอบ

นอกจากนี้ `ex.tf` อยู่ใน Terraform root เดียวกัน จึงถูกโหลดร่วมกับไฟล์อื่น และขณะนี้มีการประกาศ provider และ resource ซ้ำ รวมถึงอ้างอิงตัวแปรและ resource ที่ยังไม่มี ต้องจัดการไฟล์ตัวอย่างและทำ TODO ให้ครบก่อนใช้คำสั่งจริง โดยเฉพาะ `apply` หรือ `destroy` การผ่าน `terraform validate` จากโฟลเดอร์อื่นไม่ได้ยืนยันว่า Day 1 ใช้งานได้

## โครงสร้างไฟล์และจุดที่นำค่าไปใช้

แผนผังนี้อ่านจากซ้ายไปขวา: ชื่อไฟล์คือจุดที่กำหนดค่า ส่วนข้อความหลัง `->` คือจุดที่นำค่าไปใช้ `[TODO]` หมายถึงโฟลที่ต้องเขียนเพิ่ม ยังไม่ทำงานครบในปัจจุบัน

```text
shoplab-infra-user15/
|
|-- lab.env.example (หรือ lab.env)
|   |-- AZ_SUBSCRIPTION_ID, AZ_TENANT_ID -> scripts/az-login.sh -> Azure login
|   |-- AZ_LOCATION -> scripts/lib.sh -> TF_VAR_location -> variable.location
|   `-- TFSTATE_RG, TFSTATE_ACCOUNT -> scripts/lib.sh -> terraform init
|
|-- scripts/
|   |-- az-login.sh -> เข้าสู่ Azure และเลือก subscription
|   `-- lib.sh -> โหลด environment และข้อมูลบัญชี Azure
|       |-- STUDENT_ID -> TF_VAR_student_id -> variable.student_id
|       |-- STUDENT_NUM -> TF_VAR_student_num -> variable.student_num
|       |-- RESOURCE_GROUP -> TF_VAR_resource_group_name -> variable.resource_group_name
|       |-- SSH public key -> TF_VAR_ssh_public_key -> variable.ssh_public_key
|       `-- ค่า backend -> day1/setup.sh -> Azure Storage remote state
|
|-- day1/
|   |-- setup.sh -> ตรวจเครื่องมือ / Azure / SSH key -> terraform init
|   |-- run.sh   -> fmt / validate / plan / apply -> ทดสอบ web_urls
|   |-- cleanup.sh -> terraform destroy -> ตรวจ resource ที่เหลือใน RG
|   `-- terraform/  (Terraform อ่านไฟล์ .tf ในโฟลเดอร์นี้ร่วมกัน)
|       |-- versions.tf     -> เวอร์ชัน Terraform, AzureRM และ backend
|       |-- providers.tf    -> AzureRM provider และ local.tags
|       |-- variables.tf    -> ประกาศชนิดและค่าเริ่มต้นของตัวแปร
|       |-- terraform.tfvars -> ค่า vm_size และ web_names
|       |-- main.tf         -> นิยาม resource บน Azure [ส่วนใหญ่เป็น TODO]
|       |-- outputs.tf      -> web_urls และ vnet_id [TODO]
|       |-- ex.tf           -> ตัวอย่างที่ Terraform โหลดร่วมด้วย; มีรายการซ้ำ
|       `-- checks/
|           |-- partB/flat.tftest.hcl   -> ตรวจ resource แบบแยกส่วนด้วย mock
|           `-- partC/module.tftest.hcl -> ตรวจ module และ vm_size validation
|
`-- modules/ (สำหรับนำไปประกอบใน Part C; ยังไม่ได้เชื่อมใน Day 1)
    |-- shop_network/ -> network และ subnet
    `-- shop_vm/      -> VM, network interface, public IP และ NSG
```

### ตัวอย่างเส้นทางของค่า

ตัวอย่างต่อไปนี้แสดงการใช้งานที่ตั้งใจให้เกิดขึ้นหลังทำ TODO ใน Part B ครบแล้ว:

```text
Azure login: user07
|-- scripts/lib.sh -> TF_VAR_student_id = user07 -> var.student_id
|   `-- main.tf -> local.name = shop-user07-day1 -> ชื่อ resource และ tags
|
`-- scripts/lib.sh -> TF_VAR_student_num = 7 -> var.student_num
    `-- main.tf -> CIDR 10.7.0.0/16 -> VNet -> subnet 10.7.1.0/24

terraform.tfvars
|-- web_names = ["web-a", "web-b"] -> var.web_names -> สร้าง resource ต่อเครื่อง
`-- vm_size = "Standard_D2s_v3" -> var.vm_size -> ขนาด VM

SSH public key -> var.ssh_public_key -> Linux VM สำหรับยืนยันตัวตน
Public IP ของ VM -> outputs.tf: web_urls -> run.sh test -> ตรวจ HTTP port 80
```

สำหรับ Part C ต้องเชื่อมค่าเข้า module และส่ง outputs กลับมายัง Day 1 ก่อน แบบทดสอบจึงจะตรวจ `module.network` และ `module.web` ได้

## 1. เตรียมระบบ

- ติดตั้ง Terraform เวอร์ชัน 1.10 ขึ้นไป, Azure CLI และเครื่องมือที่ `scripts/check-tools.sh` ตรวจสอบ
- ใช้บัญชี Azure ของแล็บที่เข้าถึง Resource Group `rg-shoplab-<student_id>` และ remote state ได้
- ค่าคอร์สเริ่มต้นอยู่ใน `lab.env.example` หากต้องเปลี่ยนค่าให้สร้าง `lab.env` จากไฟล์ตัวอย่างและแก้ค่าที่จำเป็น
- เข้าสู่ระบบและเตรียม Terraform จาก root ของ repository:

```bash
bash scripts/az-login.sh
bash day1/setup.sh
```

`setup.sh` ตรวจเครื่องมือและสิทธิ์ Azure สร้าง SSH key หากยังไม่มี และรัน `terraform init` สำหรับ Azure remote state โดยใช้ container `tfstate-<student_id>` และ key `day1-foundation.tfstate` สคริปต์ตั้งค่าตัวแปร Terraform จากบัญชีที่เข้าสู่ระบบและไฟล์ environment

## 2. กำหนด Terraform

### Part A: Provider และ State

ตั้งค่า Terraform และ AzureRM provider ใน `versions.tf` และ `providers.tf` พร้อม tags กลาง และใช้ Azure CLI authentication กับ Azure Storage backend ผ่าน Entra ID ค่า backend ที่เหลือส่งเข้าไปตอน `setup.sh` รัน `terraform init`

### Part B: Network และ Web VM

ทำ TODO ใน `main.tf` และ `outputs.tf` ตามลำดับ:

1. สร้างชื่อกลางและ CIDR `10.<student_num>.0.0/16` แล้วอ้างอิง Resource Group ของผู้เรียนที่มีอยู่
2. สร้าง Virtual Network และ public subnet โดยใช้ `cidrsubnet` เช่น `user07` ใช้ `10.7.1.0/24`
3. สร้าง Network Security Group ที่อนุญาต HTTP port 80
4. สร้าง Public IP, Network Interface และเชื่อม NSG สำหรับแต่ละชื่อใน `web_names`
5. สร้าง Linux VM แต่ละเครื่อง พร้อม SSH public key และ `custom_data` จาก template สำหรับติดตั้งเว็บ
6. ตั้งเวลาปิด VM เวลา 18:00 น. ตามเวลาไทย
7. ส่งออก `web_urls` เป็น map ชื่อเครื่องไปยัง URL และส่งออก `vnet_id`

ค่าเริ่มต้นคือ VM `web-a` และ `web-b` ขนาด `Standard_D2s_v3` ดูรายละเอียดและ assertions ได้ใน `checks/partB/flat.tftest.hcl`

### Part C: Modules และ Validation

ปรับ configuration ให้ใช้ modules สำหรับ network และ web ตามแบบทดสอบ Part C และเพิ่ม validation ให้ `vm_size` รับเฉพาะ `Standard_D2s_v3` ตรวจสอบ module outputs และกรณีขนาด VM ที่ไม่อนุญาตด้วย `checks/partC/module.tftest.hcl`

## 3. ตรวจและสร้างทรัพยากร

หลังเขียน configuration ของแต่ละ Part แล้ว สามารถรัน mock test ที่เกี่ยวข้องได้ โดยไม่สร้างทรัพยากรจริง:

```bash
terraform -chdir=day1/terraform test -test-directory=checks/partB
terraform -chdir=day1/terraform test -test-directory=checks/partC
```

Part B และ Part C ตรวจโครงสร้างคนละแบบ ให้รันแบบทดสอบตามขั้นที่กำลังทำ หลังทำ configuration ให้สมบูรณ์และเตรียม backend แล้ว ให้ดูแผนก่อนสร้างจริง:

```bash
bash day1/run.sh plan
bash day1/run.sh apply
```

`plan` ตรวจ `terraform fmt`, `validate` และรัน `tflint` หากติดตั้งไว้ จากนั้นแสดงแผน ส่วน `apply` ตรวจซ้ำ สร้าง plan และขอคำยืนยันก่อนสร้างทรัพยากรจริงบน Azure ซึ่งอาจมีค่าใช้จ่าย

หลัง apply สคริปต์จะทดสอบ URL จาก output `web_urls` โดยรอให้หน้าเว็บมีข้อความ `ShopLab · <STUDENT_ID>` และตรวจ plan อีกครั้งว่ายังมีการเปลี่ยนแปลงหรือไม่ หากต้องการทดสอบซ้ำ:

```bash
bash day1/run.sh test
```

การตรวจ HTTP และ plan ในขั้น test แสดงคำเตือนเมื่อไม่ผ่าน จึงควรอ่านผลลัพธ์ประกอบด้วย

## 4. ล้างทรัพยากร

เมื่อจบแล็บ ให้ตรวจ state และทรัพยากรก่อนยืนยันการลบ:

```bash
bash day1/cleanup.sh
```

สคริปต์จะขอคำยืนยันก่อน `terraform destroy` แล้วแสดงทรัพยากรที่ยังเหลือใน Resource Group ของผู้เรียน ตรวจสอบรายการที่ค้างและค่าใช้จ่ายเพิ่มเติมด้วยตนเอง หากต้องการข้ามคำถามยืนยัน ใช้ `bash day1/cleanup.sh -y` ด้วยความระมัดระวัง