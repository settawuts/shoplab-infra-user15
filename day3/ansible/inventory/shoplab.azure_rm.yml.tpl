# Dynamic inventory: หา VM จาก Azure ตาม RG ของตัวเอง แล้วจัดกลุ่มตาม Tag Role
# (day3/setup.sh สร้าง shoplab.azure_rm.yml จากไฟล์นี้; ชื่อไฟล์ต้องลงท้าย azure_rm.yml)
plugin: azure.azcollection.azure_rm
auth_source: cli                 # ใช้ session จาก az login
include_vm_resource_groups:
  - __RESOURCE_GROUP__
plain_host_names: true           # inventory_hostname = ชื่อ VM
keyed_groups:
  - prefix: role                 # → กลุ่ม role_web, role_db
    key: tags.Role | default('none')
exclude_host_filters:
  - tags.Day | default('') != 'day3'
  - powerstate != 'running'
hostvar_expressions:
  ansible_host: public_ipv4_address | first
  private_ip_address: private_ipv4_addresses | first
