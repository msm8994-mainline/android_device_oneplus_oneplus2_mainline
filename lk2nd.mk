#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Boot and recovery images with lk2nd in front

LK2ND_PADDED := $(TARGET_OUT_INTERMEDIATES)/LK2ND_OBJ/lk2nd-padded.img
LK2ND_BOOT_ANDROID := $(TARGET_OUT_INTERMEDIATES)/LK2ND_OBJ/boot-android.img
LK2ND_RECOVERY_ANDROID := $(TARGET_OUT_INTERMEDIATES)/LK2ND_OBJ/recovery-android.img

# Rebuild lk2nd when its sources change
$(INSTALLED_LK2NDIMAGE_TARGET): \
	$(shell find $(LK2ND_SOURCE) -type f -not -path '*/.git/*')

$(LK2ND_PADDED): $(INSTALLED_LK2NDIMAGE_TARGET)
	$(hide) size=$$(stat -c %s $<); \
	if [ $$size -gt $(TARGET_LK2ND_ACTUAL_BOOTIMG_OFFSET) ]; then \
		echo "$<: $$size bytes, more than $(TARGET_LK2ND_ACTUAL_BOOTIMG_OFFSET)" >&2; \
		exit 1; \
	fi
	$(hide) mkdir -p $(dir $@)
	$(hide) cp $< $@
	$(hide) truncate -s $(TARGET_LK2ND_ACTUAL_BOOTIMG_OFFSET) $@

$(INSTALLED_BOOTIMAGE_TARGET): $(MKBOOTIMG) $(INTERNAL_BOOTIMAGE_FILES) \
		$(call bootimage-to-kernel,$(INSTALLED_BOOTIMAGE_TARGET)) $(LK2ND_PADDED)
	$(call pretty,"Target boot image: $@")
	$(hide) $(MKBOOTIMG) --kernel $(call bootimage-to-kernel,$@) \
		$(INTERNAL_BOOTIMAGE_ARGS) $(INTERNAL_MKBOOTIMG_VERSION_ARGS) \
		$(BOARD_MKBOOTIMG_ARGS) --output $(LK2ND_BOOT_ANDROID)
	$(hide) cat $(LK2ND_PADDED) $(LK2ND_BOOT_ANDROID) > $@
	$(call assert-max-image-size,$@,$(BOARD_BOOTIMAGE_PARTITION_SIZE))

$(INSTALLED_RECOVERYIMAGE_TARGET): $(recoveryimage-deps) $(LK2ND_PADDED)
	$(call pretty,"Target recovery image: $@")
	$(call build-recoveryimage-target,$(LK2ND_RECOVERY_ANDROID))
	$(hide) cat $(LK2ND_PADDED) $(LK2ND_RECOVERY_ANDROID) > $@
	$(call assert-max-image-size,$@,$(BOARD_RECOVERYIMAGE_PARTITION_SIZE))
