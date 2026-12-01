Optional. Anything placed here is copied into /usr/lib/firmware/updates in the
image, which the kernel searches before /usr/lib/firmware.

Generic Qualcomm firmware (Iris video codec, Adreno, ...) comes from the
linux-firmware-qcom package, installed automatically. What is NOT in
linux-firmware are the Thor's signed DSP blobs, which must be pulled from the
Android vendor/firmware partitions of your own device:

    firmware/qcom/sm8550/ayntec/thor/adsp.mbn  (+ adsp_dtb.mbn, adsp*.jsn, ...)
    firmware/qcom/sm8550/ayntec/thor/cdsp.mbn  (+ cdsp_dtb.mbn, cdsp*.jsn, ...)

Without them the log shows "remoteprocN: request_firmware failed: -2". It is
non-fatal (no audio/DSP features), the system still boots.

To see the exact filenames the kernel wants, boot and run:
    sudo dmesg | grep -i "firmware load"
