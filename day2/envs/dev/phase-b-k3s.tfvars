# ช่วงบ่าย (~5 ชม.): ลบ web VM แล้วใช้ k3s (Standard_D2s_v3, 2 vCPU / 8 GB) + Argo CD แทน DNS ย้ายไปชี้ k3s
web_count  = 0
enable_k3s = true
k3s_size   = "Standard_D2s_v3"
