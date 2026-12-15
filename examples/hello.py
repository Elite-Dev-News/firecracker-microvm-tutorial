import platform, os
print("hello from", platform.node(), "kernel", platform.release())
print("cpus:", os.cpu_count())
