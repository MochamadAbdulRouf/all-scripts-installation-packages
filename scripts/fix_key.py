import subprocess
import sys
import os

def fix_ssh_permissions(filepath):
    if not os.path.exists(filepath):
        print(f"Error: File '{filepath}' tidak ditemukan.")
        return

    username = os.environ.get("USERNAME")
    print(f"Mengatur izin untuk: {filepath} (User: {username})...")

    try:
        # 1. Hapus inheritance (izin bawaan folder)
        subprocess.run(["icacls", filepath, "/inheritance:r"], check=True, stdout=subprocess.DEVNULL)

        # 2. Berikan izin baca (Read-only) hanya ke user saat ini
        subprocess.run(["icacls", filepath, "/grant:r", f"{username}:R"], check=True, stdout=subprocess.DEVNULL)

        # 3. Hapus akses CodexSandboxUsers jika masih menempel
        subprocess.run(["icacls", filepath, "/remove", "MYZUQE\\CodexSandboxUsers"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        print("✅ Berhasil! File key sekarang sudah aman dan siap dipakai SSH.")
    except subprocess.CalledProcessError:
        print("❌ Gagal mengubah izin. Coba jalankan CMD sebagai Administrator.")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Cara pakai: python fix_key.py <nama_file.pem>")
    else:
        fix_ssh_permissions(sys.argv[1])


# folow this command to use script
# python C:\Users\YOURDEVICE\fix_key.py key-serv-1.pem
