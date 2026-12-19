# فرع الأداء الأقصى ودعم KernelSU Next

فرع `ksu-next-oneui7` منفصل عن `main`: يختار حاكم CPUFreq `performance` افتراضيًا، ويدمج KernelSU Next داخل النواة. يطلب الحاكم أعلى تردد تسمح به سياسة CPUFreq النشطة؛ لا يضيف هذا ترددًا جديدًا، ولا يضمن أن خدمات طاقة One UI ستُبقيه مفعّلًا بعد الإقلاع.[1]

## حدود الأداء والحماية

مواصفة Qualcomm تذكر أن Kryo 670 في Snapdragon 778G يصل إلى 2.4 GHz.[2] جداول EPSS ونقاط التردد والجهد وPLL لم تتغير في هذا الفرع. لا يتضمن الفرع كسر سرعة أو تجاوزًا حراريًا. ملفات thermal وCPUFreq وclock وGPU لم تختلف عن `main` في مراجعة الفرق البرمجي. تبقى حدود العتاد والحرارة وسياسة النظام هي صاحبة القرار النهائي في التردد الفعلي.

حاكم `performance` يجعل الطلب الافتراضي أكثر اندفاعًا من نسخة `main` المتوازنة التي تستخدم `schedutil`. قد يزيد استهلاك البطارية والحرارة. KernelSU Next يضيف إدارة root فقط؛ لا يرفع أداء المعالج بذاته.

## تكامل KernelSU Next

المصدر مثبت على الوسم الرسمي `v3.4.0-legacy` والالتزام `8af3d4fec33be32fa5d3f8dae4f380fac45bf2cd`.[3] الإعداد المحلول يثبت `CONFIG_KSU=y` و`CONFIG_KSU_SYSCALL_TABLE_HOOK=y`، ويترك `CONFIG_KSU_KPROBES_HOOK` و`CONFIG_CPU_FREQ_DEFAULT_GOV_SCHEDUTIL` معطلين. اختيار syscall-table hook متوافق مع توجيه upstream لدمج non-GKI، ومع ملاحظة مصدر legacy عن hook على نواة أقدم من 5.10.[4]

أظهر التجميع الأول أن مصدر upstream يستدعي `__p4d_to_phys` في فرع P4D مطويّ غير متاح في إعداد ARM64 ذي ثلاثة مستويات لهذا الجهاز. أُضيف حارس توافق محلي صغير إلى [ملف الرقعة](patches/kernelsu-next-v3.4.0-legacy-arm64-folded-p4d.patch)، ويطبقه [build_kernel_zip.sh](build_kernel_zip.sh) تلقائيًا على نسخة submodule النظيفة. اختُبر الملف الذي فشل وحده ثم اكتمل البناء الكامل.

أخرج البناء حجم توقيع KernelSU Manager المتوقع `0x3e6` وبصمة SHA-256 التالية: `79e590113c4c4c0c222978e413a5faa801666957b1212a328e46c00c69821bf7`.[5] لم يُفحص ملف APK المثبت على الهاتف، ولم يُختبر ظهور Manager أو منح root. لقطة المستخدم السابقة التي تعرض `v2 signature not found` تجعل اختبار المطابقة على الجهاز ضروريًا؛ نتيجة البناء وحدها لا تثبت نجاح Manager.

## نتيجة البناء المحلي

اكتمل بناء النواة كـ`5.4.289-Zine-Kernel-v1`. تكوين البناء يختار `performance` ويضم KernelSU Next مع syscall-table hook. حزمة TWRP الناتجة اسمها `Zine_2026-12-19_One-UI_KernelSU_Next-v3.4.0-legacy_a52sxq.zip`، واجتازت فحص SHA-256 واختبار بنية ZIP. تحتوي `boot.img` و`dtbo.img` و`vendor_boot.img`. طابقت أسماء وحدات `.ko` المبنية والمعبأة بالكامل: 84 اسمًا في كل مجموعة.

بصمة الحزمة هي `6c5ff0b5600bce2cd55d19b240e89c293bdd50375a9ebec07973456d671ec3d1`. سجل البناء الكامل هو `build_2026-12-19_ksu-next-peak-retry1.log`. فشل تشغيل GitHub Actions الأحدث [50554104454](https://github.com/ZineFather/zine-kernel-a52s/actions/runs/50554104454) قبل تنفيذ أي خطوة؛ تعرض بيانات الوظيفة صفر خطوات ولا تعرض اسم runner، ولم يتوفر سجل للوظيفة. كما فشل التشغيل السابق `50528421385` قبل الخطوات. إذن البناء والتغليف متحققان محليًا فقط، ولا يوجد تحقق CI ناجح.

## تسجيل اختبار الحركة والجهاز الفعلي

يُظهر التسجيل المرفق تفاعلًا عاديًا مع التطبيقات. تظهر وقفة قصيرة في حركة شعار MT، ثم شاشة انتظار سوداء بمؤشر تحميل تقارب ثانية عند فتح Manus. لا توجد عدادات FPS أو frame time في التسجيل، ولا يظهر اختبار رسوم متحركة مضبوط أو قياس يحدد سبب التأخير. نص المحادثة الظاهر يذكر KernelSU Next، لكنه ليس شاشة حالة للنواة ولا يثبت أن الهاتف يعمل بها.

لم يُوصل هاتف للاختبار، كما أن `adb` غير متوفر في بيئة البناء. لا توجد نتيجة إقلاع فعلية، ولا قياسات CPU/GPU أو إطارات أو زمن فتح تطبيقات أو حرارة لهذا الفرع. يجب اختبار الحركة نفسها بعد الإقلاع مع Perfetto FrameTimeline أو Macrobenchmark قبل نسبة التقطيع إلى النواة. لا يمكن ضمان أن كل التطبيقات ستحمّل فورًا من إعداد governor وحده.

## صور الأساس والاستعادة

استُخدمت صور محلية من `local-rom-images/zinerom-oneui7/`. بصمة `boot.img` الأصلية هي `2d51c8b1f5cff456dbd2d6f47874f680aaa5a58ae5d5583ef13f48c82b5b1ddb`، وبصمة `vendor_boot.img` هي `14b91dfade9552bf2ea902b96b75649c652ea6a5358631f7927976e24e00a72c`. لم يُثبت أن هاتين الصورتين تطابقان إصدار ROM المثبت حاليًا على هاتف المستخدم؛ طابق إصدار ROM والصور قبل التفليش.

المثبت يكتب أقسام `boot` و`dtbo` و`vendor_boot`. قبل التجربة، احتفظ بنسخ مطابقة من الصور الثلاث من إصدار ROM نفسه، وتأكد من إمكانية استعادتها عبر TWRP أو Download Mode. استعادة الصور الأصلية المطابقة هي مسار التراجع الموثوق؛ إعادة تفليش ROM من دون مسح البيانات لا تضمن وحدها إصلاح bootloop.

## المراجع

[1]: https://www.kernel.org/doc/html/v4.14/admin-guide/pm/cpufreq.html "Linux CPUFreq: performance governor"
[2]: https://www.qualcomm.com/products/mobile/snapdragon/smartphones/snapdragon-7-series-mobile-platforms/snapdragon-778g-5g-mobile-platform "Qualcomm Snapdragon 778G 5G specifications"
[3]: https://github.com/KernelSU-Next/KernelSU-Next/releases/tag/v3.4.0-legacy "KernelSU Next v3.4.0-legacy release"
[4]: https://kernelsu-next.github.io/webpage/pages/how-to-integrate-for-non-gki.html "KernelSU Next integration for non-GKI kernels"
[5]: https://raw.githubusercontent.com/KernelSU-Next/KernelSU-Next/8af3d4fec33be32fa5d3f8dae4f380fac45bf2cd/kernel/Kbuild "Pinned KernelSU Next Kbuild defaults"
