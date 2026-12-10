# Retail cash register production pass

Reference: [Sharp XE-A201 manufacturer instruction manual](https://business.sharpusa.com/portals/0/downloads/Manuals/cas_man_XEA201.pdf), external view, controls, printer and specifications. The reference unit measures 330 × 428 × 280 mm; receipt paper is 57.5 mm wide. An additional period reference is the [Casio CE-300 service manual (1997)](https://www.manualslib.com/manual/827058/Casio-Ce-300-Ex-247.html).

Original fictional ECR-210 design, approximately 350 × 430 × 311 mm including its raised customer display; molded aged plastic upper cabinet, steel drawer chassis, keyed drawer lock, sloping 28-key keyboard with logical grouping, receipt printer and paper, separate dark operator/customer windows, mode switch, ventilation and serial connection. No manufacturer logo or copied textures. The receipt is static and the register is unpowered; it has no gameplay interactions. Counter, search case, and placement are preserved. Source is reusable via scenes/props/retail_cash_register.tscn.

Smoke command: godot --headless --path . --script res://tests/smoke_retail_cash_register.gd. Engine execution and rendered visual acceptance remain unverified.
