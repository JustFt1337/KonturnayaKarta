# Карта возможностей · Контурная карта и Atlas R6

Срез 3220484, содержимое обоих файлов совпадает с main a88c8e4. [К — release](release), blob 267ed738. [А — текст R6](DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt), blob bf4ebd3d. Числа — строки соответствующего файла. R6 реконструирован. Обе программы изучены статически, ни у одной исполнение не подтверждено этим исследованием.

**Как читать.** «Код» означает видимую логику, «UI» — объявленный контрол, «ключ» — начальное значение. Прочерк означает отсутствие прямого свидетельства в просмотренном месте. В — высокая уверенность в конструкции, С — средняя в сопоставлении назначения, Н — недостаточно данных о реализации. UI оценён по доступным действиям, а не по визуальной плавности. «?» в дефектах означает отсутствие доказанного локального дефекта. Р0 — первая прикладная версия, Р1 — следующее расширение, Р2 — отложить, × — исключить исполнение. Для игровых разделов допустим только редактор или представление искусственных данных. Детализация настроек и видов контролов приведена после таблицы.

## Phase 5.4 · обновление Farming

Срез #35. Историческая таблица ниже относится к раннему release; актуальные точки входа и ограничения — в [Farming Matrix](KartaCore/FarmingFoundation/Farming.md) и [Controls](KartaCore/FarmingFoundation/Controls.md).

|Элемент|Ключ|Исполнение|Статус|
|---|---|---|---|
|Predict Puffshroom Spawns (Experimental)|`puffshrooms.predict`|`FARM PUFF FORECAST` → `FARM PUFF RUN`; источник — разрешённый LocalFX `PuffshroomSporeThrow`|И, по умолчанию false|
|X-Flame 12 s window|`autofarm.autoxflame`|`FARM ABILITY WINDOWS` → `state.xflameTarget`|И, источник должен прислать явный payload|
|Precision Maintain|`autofarm.farmprecise`, `autofarm.farmprecisemark`|`FARM ABILITY WINDOWS` → `state.precisionMaintainTarget`|И, привязано к живой GUI-плитке|

|Возможность|Карта|Atlas|Различия логики, архитектуры и настроек|UI и дефекты / риск|Уверенность|Самостоятельный аналог|
|---|---|---|---|---|---|---|
|Запуск и остановка|код 4,66783,67169|код 154–198,46024|общие флаги и цикл против именованных задач и общего context|прямое управление потоком К, изменение task1 А 52241|В|Р0 жизненный цикл|
|Ресурсы|1294–1357|403–445|таблицы handles с явным Cancel у обеих|нет надёжного индикатора активности, замена ключа и устаревшие записи|В|Р0 Registry|
|Ошибки и статус|66763–66773|46071,46148|общий pcall с фильтром текста против локальных вызовов|К может скрывать ошибку, в А результат не типизирован|В|Р0 ограниченный журнал|
|Порядок работ|66751–66780|154–198,46101|фиксированный порядок против порядка регистрации и вспомогательного обхода|обе схемы не дают универсального редактора весов|В|Р0 числовой приоритет|
|Навигация|8135–8145|66783–70664|11 вкладок включая Stats, у А отдельные Webhook и Config|группы общие, имена не гарантируют одинаковые редакторы|В|Р0 Showcase, поиск|
|Обзор и статистика|66932,67092, сброс|66784, graphstatus1/2|статистика по полям против статуса и графика|К локальная сводка, А шире параметры отчёта, точность ?|С|Р0 карточки и итоги|
|Выбор профиля и загрузка|69888,69975|1236–1260,70284,70381|обе имеют выбор и загрузку, А сливает известные ключи|ошибки формата А обрабатываются, атомарность обоих не доказана|В|Р0 проверяемый пакет|
|Создание, импорт, экспорт, удаление|69937–70012|70341–70470|JSON, у К видимое переименование 69913|А сообщает недоступность Blue/Red 70440–46, К больше операций|В|Р0 снимки, ручной JSON|
|Готовые пресеты|70051–70100|1289–1304,70418|группы EarlyGame/BlueHive/RedHive/ALTS против начального Preset 1|у К явные подборки, покрытие А частичное|В|Р0 пресеты|
|Внешний вид|адаптер 5165,5552|vars 595, UI 70513|в А title/background/scale/color, отдельный KartaUI имеет темы и плотность|возможности dist не приписываются release|С|Р1 тема и масштаб|
|Поля, интервал, переключение|85–92,67300|613,66815|field1–3, интервал, у А multiplefields в схеме|К скрывает часть строк 67338, видимость зависит от состояния|В|Р1 список и интервалы|
|Маршруты и позиции|pattern 93–97,54464|setfield/movetofield, поля позиции|у К отдельный Natro Patterns, точный аналог в А не установлен|группа К 67305, эквивалентность ?|С|Р2 редактор геометрии|
|Эффекты, звёзды, метки, Precise|98–129,67300|613–659,66867|группы флагов К, именованные шаги А включая precise и xflame|богатый набор у обеих, порядок различается|С|Р1 условия|
|Токены и фильтры|130–133, Priority Tokens|prioritytoken, dupedtokens, tokenlink|приоритет списка и фильтры, одинаковая семантика не доказана|в А явное деление задач, в К список|С|Р0 ранжирование|
|Coco Combo и Boost Assist|67301,106–108|746,71388–71449|А отдельный режим с записью в текущую задачу, К группа Combo|в А конфликт владения, наличие Combo не подтверждает Assist|В|×|
|Конвертация и пороги|272–293,67302|781–802,67064|convertHoneyAt/honeyat, задержки и условия, разные имена|развёрнутые формы, несовместимая схема|В|Р0 пороги|
|Guiding, follow, badges|67304,67308–09|67171,67314,67358|у А отдельные задачи guiding, follow, badges|у обеих группировка, точный порядок К ?|С|Р2 фильтры|
|Sprouts и Puffshrooms|539,599,67304–07|1112,1174,67192,67283|уровни, время, редкость, приоритеты полей|пара min/max требует согласования, дефект не доказан|В|Р0 диапазоны|
|Ориентация и перемещение|75,352,69740|595,865,70104|множитель скорости К, Smart Walk и максимум А|разные единицы walkspeed2, прямой импорт рискован|В|×|
|Боссы, таймеры, обычные противники|294,67853–60|803,67397–67587|общие группы Crab, Mondo, Vicious, Windy, у А именные операции|обе имеют таймеры, корректность ?|С|Р1 календарь|
|Ant, Snail, Commando|229,67861–63|combat.ant,67601,67609|Ant вынесен из combat в К, есть группа Commando|отдельная форма Commando в А не найдена|В|Р2 карточки|
|Stick Bug|610,60365,67991|квестовый флаг 1310|отдельные условия К, квестовый ключ А не доказывает режим|К отдельный раздел, риск вложенного v127 60404|В|×|
|Квесты, кормление, сезонные задания|139,68024–28|660,67624–67838|основные и повторяемые задания, в А отдельный приоритет NPC 42579–42612|А явный выбор 67737, К приоритет не подтверждён|В|Р0 редактор приоритетов|
|Planters, таймеры, ручной режим|393,68158,68243|921,67881,67987|слоты, время и процент, совпадение структур частичное|динамические группы в обеих, дефект ?|В|Р1 редактор расписаний|
|Nectar, циклы, месячные награды|68272,68358,68381|68033,68179,68216|повторяемые формы и вложенные параметры|проверка конфликтов циклов не подтверждена|С|Р1 шаблоны|
|Toys, усиления, дозаторы|251,341,619,68467–72|772,854,1185,68295–68518|похожие группы, К раздельные allowedBlue/Red/White|разные списки, прямое копирование настроек рискованно|В|Р2 каталог|
|Memory Match и Wind Shrine|376,68473–74|898,68600,68664|списки вариантов и отдельные разделы, у А задача windshrine|UI обеих, паритет поведения ?|С|Р2 формы|
|Beesmas и Gummy Beacon|230,68468–69|751,68426,68505|условная доступность, сезонные флаги сбрасываются 67281 и 1308|невидимая группа не означает отсутствие логики|В|Р1 условия доступности|
|Материалы, стикеры, прогресс|68475–76,68885|68765,68777,68851|одинаковые области, в А явные задачи materials, stacker, progression|правила выбора требуют сверки|С|Р1 списки|
|Blender и Glitter|262,266,63966,66980,68635|нет отдельных секций начальной схемы|у К рецепт, количество, статус и интервал|наличие Glitter в другом контексте не означает паритет|С|Р2 рецепты|
|Dapper Shop, Condenser|69069,69223|68914,69364|отдельные формы обеих, у А именные задачи|сравнение цен и результатов ?|С|Р2 таблица|
|Hive, мутации, амулеты|365,69226–80|878,69399–69429|в К редакторы Configure Mutations/Delete, у А hive и amulet|разные фильтры, оценка точности ?|С|Р1 редактор условий|
|RBC — раунды и пресеты|550–598,64594,65150|1123–1173,46938|Blue против Red, К передача управления после раунда, А minround|К подробные подсказки 69508, перенос уже выполнен с изменениями|В|сохранить|
|RBC — пчёлы и задания|63600,69446,69462|46281,46538,69752|К индивидуальный стартовый раунд, А beepriority|К специализированный редактор, паритет не требуется|В|Р0 только общий принцип|
|RBC — материалы, Drives, усиления|63885,69448–69525|69731, материалы 1123–73|К отдельные правила Drives, окна Gold, Dice, Glitter|К больше отдельных контролов, исход игры ?|В|сохранить|
|RBC — улучшения, экипировка и амулеты|64178,69590,69669|69790,69804,69853|в К demonrounds и пулы когов, в А маски и инструменты по цвету|универсальный паритет экипировки не подтверждён|В|сохранить|
|Dashboard, отчёты и графики|649,46409,69677|1213,44723,69871–70067|А больше категорий событий и график, К Dashboard|внешние данные и секреты исключены|В|Р0 локальная история|
|Debug, видимость и Anti Lag|186,70116–70439|711,70670,70762|группы скрытия объектов и консоль|разные списки, выигрыш FPS не измерен|С|Р1 локальные фильтры|
|Служебные механизмы клиента|334,70127|847,71275|в обеих присутствуют специальные клиентские разделы|не проверялись и исключены из продукта|В по UI|×|

### Сверка RBC

[PORT_REVIEW](RBCResearch/PORT_REVIEW.md) описывает предыдущую итерацию. В текущем литерале К 550–598 **47 верхнеуровневых полей**, включая goldwindows с тремя флагами. У А 49. Историческая цифра 58 не совпадает с этим срезом. Повторно переносить раздел целиком оснований нет. Пересечение имён не доказывает совместимость сохранений. Независимый RBCResearch сохранён без подключения к приложению.

### Указатель настроек

Каждая строка — путь до листа в стартовых таблицах, включая пустые таблицы. В ячейке номер объявления и через / первое точное обращение cfg.путь либо configSettings.путь после таблицы до основной разметки UI (К до 66932, А до 66783). Обращение может быть записью или проверкой. Алиасы, вычисляемые ключи и динамические записи не покрыты. Значения по умолчанию сравниваются буквально. Отсутствие совпадения пути не доказывает отсутствие функции. Качество UI, риски, допустимость и приоритет относятся к семейству в основной таблице.

|Путь|К|А|Стартовые значения|
|---|---|---|---|
|amulet.ant|203/45518|730|совпадают|
|amulet.ant2|204|731|совпадают|
|amulet.ant3|205|—|—|
|amulet.ant4|206|—|—|
|amulet.antold|—|732|—|
|amulet.cog|—|733|—|
|amulet.cog2|—|734|—|
|amulet.cogold|—|735|—|
|amulet.cogpools|217|—|—|
|amulet.cogtiers|216|—|—|
|amulet.kb|207/45518|736|совпадают|
|amulet.kb2|208|737|совпадают|
|amulet.kb3|209|—|—|
|amulet.kb4|210|—|—|
|amulet.kbold|—|738|—|
|amulet.moon|—|742/40312|—|
|amulet.moon4|211/45659|—|—|
|amulet.rbc|212/45518|—|—|
|amulet.rbc2|213|—|—|
|amulet.rbc3|214|—|—|
|amulet.rbc4|215|—|—|
|amulet.rolldouble|—|744/42143|—|
|amulet.sb|218/45518|—|—|
|amulet.sb2|219|—|—|
|amulet.sb3|220|—|—|
|amulet.sb4|221|—|—|
|amulet.snail|222/45518|739|совпадают|
|amulet.snail2|223|740|совпадают|
|amulet.snail3|224|—|—|
|amulet.snail4|225|—|—|
|amulet.snailold|—|741|—|
|amulet.star|—|743/40312|—|
|amulet.star3|226/45578|—|—|
|amulet.star4|227/45578|—|—|
|ant.antpass|229/56292|—|—|
|ant.enabled|229/61009|—|—|
|antilag.balloons|194|721|совпадают|
|antilag.bees|192|719/41488|совпадают|
|antilag.blooms|—|717|—|
|antilag.bssui|199|726|совпадают|
|antilag.decorations|196|723|совпадают|
|antilag.dupedtokens|190|716/41864|совпадают|
|antilag.flowers|193|720|совпадают|
|antilag.honeytokens|—|713|—|
|antilag.main|200|727|совпадают|
|antilag.marks|—|718/42044|—|
|antilag.norender|197|724|совпадают|
|antilag.particles|188/44881|714/41206|совпадают|
|antilag.players|198|725|совпадают|
|antilag.precise|189/44862|715/41121|совпадают|
|antilag.stations|191|—|—|
|antilag.textures|195|722|совпадают|
|antilag.tokens|187|712|совпадают|
|assist.combococonuts|—|748|—|
|assist.enabled|—|747|—|
|assist.showers|—|749|—|
|autoBlender.autoClaim|268|—|—|
|autoBlender.count|270|—|—|
|autoBlender.enabled|267|—|—|
|autoBlender.recipe|269|—|—|
|autoGlitter.enabled|263|—|—|
|autoGlitter.interval|264/63966|—|—|
|autofarm.autodig|88|621|совпадают|
|autofarm.autoguidingstar|103/8885|—|—|
|autofarm.autogummystar|99/58266|—|—|
|autofarm.autopopstar|98/8879|—|—|
|autofarm.autoscorchingstar|101/9261|—|—|
|autofarm.autosprinkler|87/56400|—|—|
|autofarm.autoxflame|100|—|—|
|autofarm.badgebl|137|—|—|
|autofarm.badgep|136|—|—|
|autofarm.badges|—|655/57529|—|
|autofarm.badgesbl|—|656|—|
|autofarm.badgesclaim|135|658|совпадают|
|autofarm.badgesp|—|657|—|
|autofarm.balloons|—|646/40430|—|
|autofarm.blooms|—|628/60176|—|
|autofarm.bubbles|—|630/60895|—|
|autofarm.clouds|—|645|—|
|autofarm.coconuts|—|631/60355|—|
|autofarm.comboamount|108|634/58652|разные|
|autofarm.combococonuts|—|632|—|
|autofarm.combofield|107|633|совпадают|
|autofarm.dupedtokens|133|635/59728|разные|
|autofarm.dupedtokens2|—|652|—|
|autofarm.enabled|86/54575|619/40302|совпадают|
|autofarm.farmbadges|134|—|—|
|autofarm.farmballoons2|128/8972|—|—|
|autofarm.farmblooms|109/9308|—|—|
|autofarm.farmbubbles|111/8879|—|—|
|autofarm.farmclouds|127/8998|—|—|
|autofarm.farmcoconuts|112/8853|—|—|
|autofarm.farmcombococonuts|106/8853|—|—|
|autofarm.farmdupedtokens|113/9019|—|—|
|autofarm.farmfireflies|114/9325|—|—|
|autofarm.farmfires|115/9261|—|—|
|autofarm.farmfuzzbombs|116/8883|—|—|
|autofarm.farmleaves|117/9278|—|—|
|autofarm.farmmarks|118/8877|—|—|
|autofarm.farmmeteorshowers|119/8841|—|—|
|autofarm.farmpetals|110/8916|—|—|
|autofarm.farmposenabled|130|648|совпадают|
|autofarm.farmposition|131|649|совпадают|
|autofarm.farmprecise|120/8881|—|—|
|autofarm.farmprecisemark|121/8881|—|—|
|autofarm.farmpuppyball|124|—|—|
|autofarm.farmshowers|125/8845|—|—|
|autofarm.farmtriangulate|126/8889|—|—|
|autofarm.field1|90/43810|614/49736|совпадают|
|autofarm.field2|91|615|совпадают|
|autofarm.field3|92|616|совпадают|
|autofarm.fieldinterval|89|617|совпадают|
|autofarm.flames|—|638|—|
|autofarm.fuzzbombs|—|639/41427|—|
|autofarm.guiding|—|653/41426|—|
|autofarm.guidingfieldblacklist|104|—|—|
|autofarm.guidingfieldsbl|—|654/57054|—|
|autofarm.gummy|—|627/58046|—|
|autofarm.ignorehoney|—|647/61227|—|
|autofarm.ignorehoneytokens|129|—|—|
|autofarm.marks|—|640/61119|—|
|autofarm.multiplefields|—|618|—|
|autofarm.pattern|97/54464|—|—|
|autofarm.patternblacklist|94|—|—|
|autofarm.patternenabled|93|—|—|
|autofarm.patternstart|95/54465|—|—|
|autofarm.petals|—|629/60176|—|
|autofarm.pop|—|626/58040|—|
|autofarm.precise|—|641|—|
|autofarm.precisemark|—|642|—|
|autofarm.precisemarkstand|—|643/59626|—|
|autofarm.precisemin|123|—|—|
|autofarm.priority|—|651|—|
|autofarm.prioritytokens|132/57074|—|—|
|autofarm.scorching|—|622/58045|—|
|autofarm.scorchingscore|102/48488|623|совпадают|
|autofarm.showers|—|644|—|
|autofarm.smileyboosts|—|636/59732|—|
|autofarm.smileyboosts2|—|637/59732|—|
|autofarm.smileytime|105/49658|—|—|
|autofarm.sprinklerpos|96/47977|650/58947|совпадают|
|autofarm.sprinklers|—|620|—|
|autofarm.trackprecise|122|—|—|
|autofarm.xflame|—|624|—|
|autofarm.xflametokens|—|625/59156|—|
|autoquest.allowedplanters|163/55021|686/52724|совпадают|
|autoquest.ants|150/9278|672/41985|совпадают|
|autoquest.bearpriority|—|687|—|
|autoquest.bearpriority2|—|688|—|
|autoquest.beebear|169|694/1308|совпадают|
|autoquest.bestbluefield|142|663|совпадают|
|autoquest.bestredfield|143|664|совпадают|
|autoquest.bestwhitefield|144|665|совпадают|
|autoquest.blackbear|172|697|совпадают|
|autoquest.blackbear2|179|704|совпадают|
|autoquest.blooms|159/8916|—|—|
|autoquest.brownbear|180|705|совпадают|
|autoquest.buckobee|181|706|совпадают|
|autoquest.claim|—|662/53553|—|
|autoquest.claim2|141/61866|—|—|
|autoquest.craft|157|681|совпадают|
|autoquest.dapperbear|176|701|совпадают|
|autoquest.dupedtokens|153/9019|677/57256|совпадают|
|autoquest.enabled|140/9795|661/43841|совпадают|
|autoquest.feedbees|164|689|совпадают|
|autoquest.goo|148|670|совпадают|
|autoquest.goomethod|145|666|совпадают|
|autoquest.gummybear|170|695/1309|совпадают|
|autoquest.honeybee|183|708|совпадают|
|autoquest.items|—|682|—|
|autoquest.levelbees|165|690|совпадают|
|autoquest.memorymatch|155|679|совпадают|
|autoquest.mobs|149|671|совпадают|
|autoquest.motherbear|173|698|совпадают|
|autoquest.nearblooms|—|676|—|
|autoquest.oldtool|161/65992|—|—|
|autoquest.onett|177|702|совпадают|
|autoquest.pandabear|174|699|совпадают|
|autoquest.petals|—|675/60176|—|
|autoquest.planters|162/9795|685/43842|совпадают|
|autoquest.polarbear|184|709|совпадают|
|autoquest.pollen|147|669|совпадают|
|autoquest.puffshrooms|152|674/51336|совпадают|
|autoquest.ragetokens|151|673|совпадают|
|autoquest.rileybee|182|707|совпадают|
|autoquest.rj|167|692|совпадают|
|autoquest.rjbl|168|693|совпадают|
|autoquest.sciencebear|175|700|совпадают|
|autoquest.sharebeans|156|680|совпадают|
|autoquest.spiritbear|178|703|совпадают|
|autoquest.stickbug|171|696/1310|совпадают|
|autoquest.tools|160|684|совпадают|
|autoquest.toys|158|683|совпадают|
|autoquest.treats|166|691|совпадают|
|autoquest.windshrine|154/66865|678|совпадают|
|autoquest.xmas|146|667/1311|совпадают|
|autoquest.xmasprio|—|668|—|
|beesmas.beesmasfeast|231/57645|752|совпадают|
|beesmas.candles|232/57871|753|совпадают|
|beesmas.coolbreeze|247/58532|767/58239|совпадают|
|beesmas.gingerbreadhouse|233/57621|754|совпадают|
|beesmas.gummybeacon|238/9114|760/40232|совпадают|
|beesmas.gummybeacon2|239/57613|761|совпадают|
|beesmas.gummybeacon3|240/66516|762/57087|совпадают|
|beesmas.honeymaskforwreath|242/56858|—|—|
|beesmas.honeymaskwreath|—|768/58290|—|
|beesmas.onettlidart|234/57649|755|совпадают|
|beesmas.partymobsbl2|246/65174|766|совпадают|
|beesmas.partyspawn|245/65273|765|совпадают|
|beesmas.roboparty|244/9364|764|совпадают|
|beesmas.samovar|235/57729|756|совпадают|
|beesmas.snowbear|243/60897|763|совпадают|
|beesmas.snowflake|248/57981|769/57824|совпадают|
|beesmas.snowflakeAt|249/57981|—|—|
|beesmas.snowflakeat|—|770/57825|—|
|beesmas.snowmachine|237/57637|758|совпадают|
|beesmas.stockings|236/57629|757|совпадают|
|beesmas.wintermm|241/57846|759|совпадают|
|boosters.allowed|253/43783|774/50420|совпадают|
|boosters.allowedBlue|254|—|—|
|boosters.allowedRed|255|—|—|
|boosters.allowedWhite|256|—|—|
|boosters.dicetime|—|779|—|
|boosters.enabled|—|773/47253|—|
|boosters.enabled2|252/9253|—|—|
|boosters.fieldsbl|—|775/47258|—|
|boosters.fieldsblacklist|257/43649|—|—|
|boosters.min|260/43734|778/47275|совпадают|
|boosters.required|258/43934|776|совпадают|
|boosters.wanted|259/43698|777|совпадают|
|combat.ant|—|843/55162|—|
|combat.antpass|—|844/55222|—|
|combat.aphid|—|815/40869|—|
|combat.avoidmobs|295/58673|814/40904|совпадают|
|combat.babylove|330|810/49157|совпадают|
|combat.babylovefarm|—|811/49161|—|
|combat.beetle|—|817|—|
|combat.commandohelp|323/8887|—|—|
|combat.commandomethod|321/59851|—|—|
|combat.commandoshell|322/59882|—|—|
|combat.crab|—|835/48841|—|
|combat.crabmethod|318/60676|836/48545|совпадают|
|combat.craboil|319/60719|837|совпадают|
|combat.demonmask|324/56359|804/58293|совпадают|
|combat.dmwhitelist|325/56359|805|совпадают|
|combat.donatevials|310/56526|—|—|
|combat.giftedvicious|304/61019|—|—|
|combat.killAphid|296/66632|—|—|
|combat.killLadybug|311|—|—|
|combat.killMantis|314|—|—|
|combat.killRhinoBeetle|312|—|—|
|combat.killScorpion|315|—|—|
|combat.killSpider|313|—|—|
|combat.killWerewolf|316|—|—|
|combat.killcommando|320/8887|—|—|
|combat.killcrab|317/64996|—|—|
|combat.killkingbeetle|332|—|—|
|combat.killmondochick|298|—|—|
|combat.killtunnelbear|331|—|—|
|combat.killvicious|303/8874|—|—|
|combat.killwindy|307/8914|—|—|
|combat.kingbeetle|—|813/49424|—|
|combat.ladybug|—|816|—|
|combat.lootmondo|299/60265|839|совпадают|
|combat.mantis|—|819|—|
|combat.mondo|—|838/50551|—|
|combat.mondochicktime|300/60157|—|—|
|combat.mondoprep|301/60096|841/50569|совпадают|
|combat.mondopreptime|302/60112|842/50569|совпадают|
|combat.mondotime|—|840|—|
|combat.scorpion|—|820|—|
|combat.snail|297/66318|845/57162|совпадают|
|combat.spider|—|818|—|
|combat.starsaw|328/56432|808|совпадают|
|combat.starsaw2|—|809|—|
|combat.stingers|326/56431|806|совпадают|
|combat.stingers2|—|807|—|
|combat.tunnelbear|—|812/49120|—|
|combat.vialsdonate|—|833|—|
|combat.vialsmin|—|834|—|
|combat.vicious|—|822/40856|—|
|combat.viciousdaily|—|823/50702|—|
|combat.viciousgifted|—|824/50712|—|
|combat.viciousignore|—|825|—|
|combat.viciousmax|305/61023|826/50732|совпадают|
|combat.viciousmin|306/61023|827/50732|совпадают|
|combat.werewolf|—|821|—|
|combat.windy|—|828|—|
|combat.windydegrade|—|831|—|
|combat.windymax|308/60354|830|совпадают|
|combat.windymaxkills|—|832|—|
|combat.windymin|309/60354|829|совпадают|
|combat.wlstarsaw|329/56432|—|—|
|combat.wlstingers|327/56431|—|—|
|convert.alwaysConvertBalloon|290/58048|—|—|
|convert.autoHoneyMask|283/56858|—|—|
|convert.balloon|—|784/58198|—|
|convert.balloonat|—|785|—|
|convert.balloonbag|—|796|—|
|convert.balloonbloat|—|797|—|
|convert.coconut|281/8853|790/60351|совпадают|
|convert.coconutAt|282/49747|—|—|
|convert.coconutat|—|791/60353|—|
|convert.convert6xBubbleBloat|291/58048|—|—|
|convert.convertField|288/57908|—|—|
|convert.convertHiveBalloon|275/58048|—|—|
|convert.convertHiveBalloonAt|276/58055|—|—|
|convert.convertHoney|273/57964|—|—|
|convert.convertHoneyAt|274/57937|—|—|
|convert.convertfield|—|799|—|
|convert.defaultMask|284/58838|—|—|
|convert.defaultmask|—|795/58298|—|
|convert.enzymes|—|800/58232|—|
|convert.festivegift|287/58553|798|совпадают|
|convert.honey|—|782/58198|—|
|convert.honeyat|—|783/57743|—|
|convert.honeymask|—|794/58290|—|
|convert.instant|—|792|—|
|convert.instantToggle|285/58019|—|—|
|convert.instantType|286/57907|—|—|
|convert.instants|—|793|—|
|convert.precisestand|—|788/41098|—|
|convert.precisestandat|—|789/59239|—|
|convert.resetWhenConverting|289/58056|—|—|
|convert.resetconvert|—|801|—|
|convert.standInPrecise|279/8881|—|—|
|convert.standInPreciseAt|280/49510|—|—|
|convert.timeToWait|278/58098|—|—|
|convert.useEnzymesBalloon|292/58528|—|—|
|convert.wait|—|786/57741|—|
|convert.waitBeforeConverting|277/57936|—|—|
|convert.waittime|—|787|—|
|detected.background|335|—|—|
|detected.fastcoconut|—|849/60365|—|
|detected.fastcoconuttween|337/54364|—|—|
|detected.fastcombococonut|—|850/41215|—|
|detected.fastraretween|338/8595|—|—|
|detected.fastshower|—|848/59385|—|
|detected.fastshowertween|336/49613|—|—|
|detected.rares|339|852|совпадают|
|detected.tprare|—|851/41667|—|
|dispensers.antpass|347/57605|860|совпадают|
|dispensers.blueberry|342/57641|855|совпадают|
|dispensers.coconut|346/57895|859|совпадают|
|dispensers.glue|350/57609|863|совпадают|
|dispensers.honey|343/57601|856|совпадают|
|dispensers.robopass|348/57717|861|совпадают|
|dispensers.royaljelly|349/57617|862|совпадают|
|dispensers.strawberry|344/57875|857|совпадают|
|dispensers.treat|345/57725|858|совпадают|
|face.balloons|353/8972|866/40430|совпадают|
|face.blooms|359/9308|870/41750|совпадают|
|face.bubbles|355/8879|868/41263|совпадают|
|face.center|360/54563|871/43438|совпадают|
|face.direction|—|875|—|
|face.fires|357/7994|872/41293|совпадают|
|face.gballoons|354/8972|867/43434|совпадают|
|face.gbubbles|356/8879|869/41263|совпадают|
|face.method|363/54728|876|разные|
|face.refresh|358/54661|873|совпадают|
|face.shiftlock|361/58883|874|совпадают|
|face.sldirection|362/9538|—|—|
|hive.amount|371/46106|—|—|
|hive.bee|366/8000|879/47499|совпадают|
|hive.beetypes|370/46071|891/47942|совпадают|
|hive.buyall|—|884/47542|—|
|hive.buyall2|—|895/48243|—|
|hive.buyeggs|—|880/47636|—|
|hive.buyrj|—|882/47540|—|
|hive.buytreats|—|894/48242|—|
|hive.eggsamount|—|881/47637|—|
|hive.feedamount|—|890/48028|—|
|hive.feedtype|368/46064|889/47939|совпадают|
|hive.lvlup|—|893/48311|—|
|hive.mutas3|367/46049|—|—|
|hive.mutations2|—|892/47924|—|
|hive.neonberry|369/46141|888/48045|разные|
|hive.rjamount|—|883/47538|—|
|hive.rjbeetypes|373/46295|886/47703|совпадают|
|hive.rjrarity|374/46301|887/47704|совпадают|
|hive.rjstopgifted|—|885/47734|—|
|hive.stoprjgifted|372/46326|—|—|
|hive.targetlvl|—|896/48151|—|
|memorymatch.basic|376/57721|900|совпадают|
|memorymatch.blacklist|376|899|совпадают|
|memorymatch.extreme|376/57887|903|совпадают|
|memorymatch.mega|376/57867|901|совпадают|
|memorymatch.night|376/57713|902|совпадают|
|misc.anonymous|379|906/40174|совпадают|
|misc.autorejoin|—|909/40753|—|
|misc.autorejoin2|378/8824|—|—|
|misc.bqbuy|386/57733|913/56083|совпадают|
|misc.bqbuy2|—|915/56088|—|
|misc.bqbuyconf|387/57737|—|—|
|misc.bqdel|—|916/65286|—|
|misc.bqdel2|389/57733|917|совпадают|
|misc.bqdelconf|390/57808|—|—|
|misc.console|380|908/62886|разные|
|misc.custompatterns|381|—|—|
|misc.dapperslots|388/57757|914/56127|совпадают|
|misc.farmmultiplefields|382/66332|—|—|
|misc.follow|384/66331|910/44765|совпадают|
|misc.followfieldblacklist|385/66560|—|—|
|misc.followfieldsbl|—|911/44664|—|
|misc.mobiletoggle|—|907|—|
|misc.realpot|391|918|совпадают|
|misc.rolldouble|383/45608|—|—|
|misc.sprinkleronly|—|912/56888|—|
|misc.waxpredictor|—|919|—|
|planters.cycles.cycle1.harvestaftertime|486|1023|совпадают|
|planters.cycles.cycle1.harvestat|485|1022|совпадают|
|planters.cycles.cycle1.harvestatpercentage|484|1021|совпадают|
|planters.cycles.cycle1.ignoresmoking|483|1020|совпадают|
|planters.cycles.cycle1.planter1.field|480|1010|совпадают|
|planters.cycles.cycle1.planter1.planter|480|1009|совпадают|
|planters.cycles.cycle1.planter2.field|481|1014|совпадают|
|planters.cycles.cycle1.planter2.planter|481|1013|совпадают|
|planters.cycles.cycle1.planter3.field|482|1018|совпадают|
|planters.cycles.cycle1.planter3.planter|482|1017|совпадают|
|planters.cycles.cycle1.timetoharvest|487|1024|совпадают|
|planters.cycles.cycle2.harvestaftertime|496|1042|совпадают|
|planters.cycles.cycle2.harvestat|495|1041|совпадают|
|planters.cycles.cycle2.harvestatpercentage|494|1040|совпадают|
|planters.cycles.cycle2.ignoresmoking|493|1039|совпадают|
|planters.cycles.cycle2.planter1.field|490|1029|совпадают|
|planters.cycles.cycle2.planter1.planter|490|1028|совпадают|
|planters.cycles.cycle2.planter2.field|491|1033|совпадают|
|planters.cycles.cycle2.planter2.planter|491|1032|совпадают|
|planters.cycles.cycle2.planter3.field|492|1037|совпадают|
|planters.cycles.cycle2.planter3.planter|492|1036|совпадают|
|planters.cycles.cycle2.timetoharvest|497|1043|совпадают|
|planters.cycles.cycle3.harvestaftertime|506|1061|совпадают|
|planters.cycles.cycle3.harvestat|505|1060|совпадают|
|planters.cycles.cycle3.harvestatpercentage|504|1059|совпадают|
|planters.cycles.cycle3.ignoresmoking|503|1058|совпадают|
|planters.cycles.cycle3.planter1.field|500|1048|совпадают|
|planters.cycles.cycle3.planter1.planter|500|1047|совпадают|
|planters.cycles.cycle3.planter2.field|501|1052|совпадают|
|planters.cycles.cycle3.planter2.planter|501|1051|совпадают|
|planters.cycles.cycle3.planter3.field|502|1056|совпадают|
|planters.cycles.cycle3.planter3.planter|502|1055|совпадают|
|planters.cycles.cycle3.timetoharvest|507|1062|совпадают|
|planters.cycles.cycle4.harvestaftertime|516|1080|совпадают|
|planters.cycles.cycle4.harvestat|515|1079|совпадают|
|planters.cycles.cycle4.harvestatpercentage|514|1078|совпадают|
|planters.cycles.cycle4.ignoresmoking|513|1077|совпадают|
|planters.cycles.cycle4.planter1.field|510|1067|совпадают|
|planters.cycles.cycle4.planter1.planter|510|1066|совпадают|
|planters.cycles.cycle4.planter2.field|511|1071|совпадают|
|planters.cycles.cycle4.planter2.planter|511|1070|совпадают|
|planters.cycles.cycle4.planter3.field|512|1075|совпадают|
|planters.cycles.cycle4.planter3.planter|512|1074|совпадают|
|planters.cycles.cycle4.timetoharvest|517|1081|совпадают|
|planters.cycles.cycle5.harvestaftertime|526|1099|совпадают|
|planters.cycles.cycle5.harvestat|525|1098|совпадают|
|planters.cycles.cycle5.harvestatpercentage|524|1097|совпадают|
|planters.cycles.cycle5.ignoresmoking|523|1096|совпадают|
|planters.cycles.cycle5.planter1.field|520|1086|совпадают|
|planters.cycles.cycle5.planter1.planter|520|1085|совпадают|
|planters.cycles.cycle5.planter2.field|521|1090|совпадают|
|planters.cycles.cycle5.planter2.planter|521|1089|совпадают|
|planters.cycles.cycle5.planter3.field|522|1094|совпадают|
|planters.cycles.cycle5.planter3.planter|522|1093|совпадают|
|planters.cycles.cycle5.timetoharvest|527|1100|совпадают|
|planters.cycles.lastcycle|477/9811|1005/43873|совпадают|
|planters.cycles.started|478/9814|1006/43876|совпадают|
|planters.enabled|394/65036|922/52599|совпадают|
|planters.manual.farmfield|397/66504|925/53450|совпадают|
|planters.manual.planter1.field1|407|931|совпадают|
|planters.manual.planter1.field2|408|932|совпадают|
|planters.manual.planter1.field3|409|933|совпадают|
|planters.manual.planter1.field4|410|934|совпадают|
|planters.manual.planter1.harvest|399|927|совпадают|
|planters.manual.planter1.harvestaftertime|403|938|совпадают|
|planters.manual.planter1.harvestat|402|937|совпадают|
|planters.manual.planter1.harvestatpercentage|401|936|совпадают|
|planters.manual.planter1.ignoresmoking|405|929|совпадают|
|planters.manual.planter1.lastfield|411|935|совпадают|
|planters.manual.planter1.plant|400|928|совпадают|
|planters.manual.planter1.planter|406/66505|930/57225|совпадают|
|planters.manual.planter1.timetoharvest|404|939|совпадают|
|planters.manual.planter2.field1|422|946|совпадают|
|planters.manual.planter2.field2|423|947|совпадают|
|planters.manual.planter2.field3|424|948|совпадают|
|planters.manual.planter2.field4|425|949|совпадают|
|planters.manual.planter2.harvest|414|942|совпадают|
|planters.manual.planter2.harvestaftertime|418|953|совпадают|
|planters.manual.planter2.harvestat|417|952|совпадают|
|planters.manual.planter2.harvestatpercentage|416|951|совпадают|
|planters.manual.planter2.ignoresmoking|420|944|совпадают|
|planters.manual.planter2.lastfield|426|950|совпадают|
|planters.manual.planter2.plant|415|943|совпадают|
|planters.manual.planter2.planter|421|945|совпадают|
|planters.manual.planter2.timetoharvest|419|954|совпадают|
|planters.manual.planter3.field1|437|961|совпадают|
|planters.manual.planter3.field2|438|962|совпадают|
|planters.manual.planter3.field3|439|963|совпадают|
|planters.manual.planter3.field4|440|964|совпадают|
|planters.manual.planter3.harvest|429|957|совпадают|
|planters.manual.planter3.harvestaftertime|433|968|совпадают|
|planters.manual.planter3.harvestat|432|967|совпадают|
|planters.manual.planter3.harvestatpercentage|431|966|совпадают|
|planters.manual.planter3.ignoresmoking|435|959|совпадают|
|planters.manual.planter3.lastfield|441|965|совпадают|
|planters.manual.planter3.plant|430|958|совпадают|
|planters.manual.planter3.planter|436|960|совпадают|
|planters.manual.planter3.timetoharvest|434|969|совпадают|
|planters.method|395/9803|923/43864|совпадают|
|planters.nectar.allowedplanters|446|977|совпадают|
|planters.nectar.blacklistedfields|447|978|совпадают|
|planters.nectar.comforting|455|983|совпадают|
|planters.nectar.comfortinglastfield|470|998|совпадают|
|planters.nectar.comfortingmin|—|993|—|
|planters.nectar.comfortingmin2|465|—|—|
|planters.nectar.comfortingp|460|988|совпадают|
|planters.nectar.farmfield|450/66495|973/53449|совпадают|
|planters.nectar.harvestaftertime|453/9803|981/43864|совпадают|
|planters.nectar.harvestat|452|980|совпадают|
|planters.nectar.harvestatpercentage|451|979|совпадают|
|planters.nectar.ignorefielddeg|448|975|совпадают|
|planters.nectar.ignoresmoking|449|974|совпадают|
|planters.nectar.invigorating|459|987|совпадают|
|planters.nectar.invigoratinglastfield|474|1002|совпадают|
|planters.nectar.invigoratingmin|—|997|—|
|planters.nectar.invigoratingmin2|469|—|—|
|planters.nectar.invigoratingp|464|992|совпадают|
|planters.nectar.motivating|456|984|совпадают|
|planters.nectar.motivatinglastfield|471|999|совпадают|
|planters.nectar.motivatingmin|—|994|—|
|planters.nectar.motivatingmin2|466|—|—|
|planters.nectar.motivatingp|461|989|совпадают|
|planters.nectar.preset|445|976|разные|
|planters.nectar.refreshing|458|986|совпадают|
|planters.nectar.refreshinglastfield|473|1001|совпадают|
|planters.nectar.refreshingmin|—|996|—|
|planters.nectar.refreshingmin2|468|—|—|
|planters.nectar.refreshingp|463|991|совпадают|
|planters.nectar.satisfying|457|985|совпадают|
|planters.nectar.satisfyinglastfield|472|1000|совпадают|
|planters.nectar.satisfyingmin|—|995|—|
|planters.nectar.satisfyingmin2|467|—|—|
|planters.nectar.satisfyingp|462|990|совпадают|
|planters.nectar.timetoharvest|454/9750|982/43865|совпадают|
|planters.rewards.caustic|—|1108|—|
|planters.rewards.causticp|—|1109|—|
|planters.rewards.causticwax|535|—|—|
|planters.rewards.causticwaxp|536|—|—|
|planters.rewards.enabled|531/9769|1104|совпадают|
|planters.rewards.rewards|—|1105|—|
|planters.rewards.smoothie|532/55130|—|—|
|planters.rewards.swirled|—|1106|—|
|planters.rewards.swirledp|—|1107|—|
|planters.rewards.swirledwax|533|—|—|
|planters.rewards.swirledwaxp|534|—|—|
|puffshrooms.blacklistedfields|541/58774|—|—|
|puffshrooms.enabled|540/60284|1113/41320|совпадают|
|puffshrooms.fieldsbl|—|1120/41361|—|
|puffshrooms.highlvlpriority|542/58799|1114|совпадают|
|puffshrooms.maintain|545/58712|1115/51701|совпадают|
|puffshrooms.max|548/58772|1117/41348|совпадают|
|puffshrooms.min|547/58772|1116/41349|совпадают|
|puffshrooms.mintime|546/58764|1118/41347|совпадают|
|puffshrooms.priorityfields|543/58797|1121|совпадают|
|puffshrooms.predict|—|—|новое в Phase 5.4; по умолчанию false|
|puffshrooms.rarity|544/58778|1119/41364|совпадают|
|rbc.autobuydrives|553/64285|—|—|
|rbc.beepriorities|584/63599|—|—|
|rbc.beeprioritiesenabled|583/63598|—|—|
|rbc.beepriority|—|1140/46533|—|
|rbc.beepriorityrounds|585/63600|—|—|
|rbc.bestbluefield|586|1147/47315|совпадают|
|rbc.bestredfield|587|1148/47344|совпадают|
|rbc.bestwhitefield|588|1149/47365|совпадают|
|rbc.bluemask|—|1165|—|
|rbc.bluetool|—|1170|—|
|rbc.boosters|559|1141/47253|совпадают|
|rbc.boostersrbc|560|1142|совпадают|
|rbc.boostersround|561|1143|совпадают|
|rbc.buydrives|554/64292|1126/56725|совпадают|
|rbc.buypass|595/63844|1130/56602|совпадают|
|rbc.cogconvert|591/63557|1154/46359|совпадают|
|rbc.cogupgrades|571/63759|1158/46590|совпадают|
|rbc.demonrounds|597|—|—|
|rbc.dicetype|563|—|—|
|rbc.disableround|—|1128/56586|—|
|rbc.disableroundend|581/64634|—|—|
|rbc.driverules|556|—|—|
|rbc.enabled|551/9364|1124/41597|совпадают|
|rbc.goldcog|—|1136/47178|—|
|rbc.goldcogmax|—|1137/47178|—|
|rbc.goldcogmowers|557|—|—|
|rbc.goldwindows.Early|558|—|—|
|rbc.goldwindows.Late|558|—|—|
|rbc.goldwindows.Middle|558|—|—|
|rbc.goomethod|589|1150|совпадают|
|rbc.highestcog|590/63554|1153/46359|совпадают|
|rbc.highestcogmax|592/63554|1155/46359|совпадают|
|rbc.homepage|—|1151/47298|—|
|rbc.homepagemin|—|1152/47302|—|
|rbc.mask|—|1163/47034|—|
|rbc.maskmin|—|1164|—|
|rbc.materials|579|1138/42852|совпадают|
|rbc.materials2|—|1139/42852|—|
|rbc.materialsenabled|578/64610|—|—|
|rbc.maxround|582|—|—|
|rbc.minround|—|1129/46952|—|
|rbc.passcooldown|596/63843|1131/56605|совпадают|
|rbc.precise|569/63873|1132/56674|совпадают|
|rbc.precisemin|570/63872|1133/56675|совпадают|
|rbc.preset|552/45533|1125/46281|разные|
|rbc.quitround|—|1127/46952|—|
|rbc.redmask|—|1166/47032|—|
|rbc.redtool|—|1171|—|
|rbc.rerollbees|576/64689|1134/46477|совпадают|
|rbc.rerollbeesmax|577/64688|1135/46480|совпадают|
|rbc.rerollmin|594/63577|—|—|
|rbc.rerollquests|593/63577|1156/46351|совпадают|
|rbc.rerollquestsmin|—|1157/46352|—|
|rbc.rerollupgmax|575/64733|—|—|
|rbc.rerollupgrades|574/64734|1159/46663|совпадают|
|rbc.rerollupgradesmax|—|1160/46667|—|
|rbc.stacker|565/65051|1144/56308|совпадают|
|rbc.stackerrbc|566|1145/56308|совпадают|
|rbc.stackerround|567|1146/47023|совпадают|
|rbc.stoproundend|580|—|—|
|rbc.tool|—|1168/47391|—|
|rbc.toolmin|—|1169|—|
|rbc.trackmobs|568/64476|—|—|
|rbc.upgrades|573/63755|1161/46605|совпадают|
|rbc.upgrades2|—|1162/46605|—|
|rbc.upgradesenabled|572/63755|—|—|
|rbc.usedice|562|—|—|
|rbc.usedrives|555|—|—|
|rbc.useglitter|564|—|—|
|rbc.whitemask|—|1167|—|
|rbc.whitetool|—|1172|—|
|sprouts.amount|607/59606|1182/51003|совпадают|
|sprouts.collect|604/59720|1181/50971|совпадают|
|sprouts.enabled|600/57001|1175/50839|совпадают|
|sprouts.fieldsbl|—|1176/50801|—|
|sprouts.fieldsblacklist|601/59578|—|—|
|sprouts.left|608/59606|1183/51004|совпадают|
|sprouts.plant|603/59606|1178/50839|совпадают|
|sprouts.plantday|605/59606|1179/51009|совпадают|
|sprouts.plantnight|606/59606|1180/51009|совпадают|
|sprouts.rarity3|602/59583|—|—|
|sprouts.raritybl|—|1177/50808|—|
|stickbug.circle|612/59272|—|—|
|stickbug.enabled|611/8891|—|—|
|stickbug.loot|614/58962|—|—|
|stickbug.maintain|617/58996|—|—|
|stickbug.spawn|615/58987|—|—|
|stickbug.tickets|616/58988|—|—|
|stickbug.totem|613/59146|—|—|
|toys.condenser|—|1210|—|
|toys.conversions|623/65024|—|—|
|toys.discard|—|1203/40220|—|
|toys.discardselect|643/47882|—|—|
|toys.discardstickers|642/57854|—|—|
|toys.enabled|620/58515|1186/47020|совпадают|
|toys.farmwinds|635/43720|1194|совпадают|
|toys.hiddenstickers|627/57666|1207/42003|совпадают|
|toys.honeystorm|629/57633|1189|совпадают|
|toys.interrupt|621/65024|1187/51764|совпадают|
|toys.intwhitelist|622/65025|1188/52337|совпадают|
|toys.materials|637/56110|1198/42804|совпадают|
|toys.materials2|638/56108|1199/42800|совпадают|
|toys.meteor|628/57899|1192|совпадают|
|toys.nectarcondenser|646/57883|—|—|
|toys.nectars|647/56676|1211/56212|совпадают|
|toys.printer|—|1205/40223|—|
|toys.printereggs|645/47768|1206/55326|совпадают|
|toys.prog|624/47347|1208/53912|совпадают|
|toys.progblender|625/56645|—|—|
|toys.route|626/47253|1209/54533|совпадают|
|toys.shrineamount|634/56539|1197/56497|совпадают|
|toys.shrineitem|633/56535|1196/56495|разные|
|toys.sproutsummoner|631/57879|1191|совпадают|
|toys.stacker|—|1200/47022|—|
|toys.stackmethod|640/47826|—|—|
|toys.stackselect|641/47845|—|—|
|toys.stickerprinter|644/57653|—|—|
|toys.stickers1|—|1202/56320|—|
|toys.stickers2|—|1204/39384|—|
|toys.stickerstacker|639/47829|—|—|
|toys.tickets|—|1201/56413|—|
|toys.wealthclock|630/57625|1190/47025|разные|
|toys.windsblacklist|636/43722|—|—|
|toys.windsfieldsbl|—|1195/56994|—|
|toys.windshrine|632/56534|1193/56462|совпадают|
|vars.background|—|609|—|
|vars.cannon|83/7996|597/2513|совпадают|
|vars.color|—|611|—|
|vars.jumpshortcuts|82|598/51931|совпадают|
|vars.movement|80/974|596/2657|совпадают|
|vars.outsidefield|—|604|—|
|vars.scale|—|610|—|
|vars.smartcoconut|—|606/60428|—|
|vars.smartcombo|—|605/58718|—|
|vars.smartshower|—|607/59448|—|
|vars.smartws|—|602/58717|—|
|vars.title|—|608|—|
|vars.tweenspeed|81/10138|599/2427|совпадают|
|vars.walkdynamic|78|—|—|
|vars.walkspeed|77|601|совпадают|
|vars.walkspeed2|79|603/58719|разные|
|vars.walkspeedenabled|76|—|—|
|vars.wsenabled|—|600/58716|—|
|webhook.balloon|—|1217/44064|—|
|webhook.beequips|—|1224|—|
|webhook.console|—|1221/62815|—|
|webhook.dappershop|—|1226/44124|—|
|webhook.dashboard|651/8062|1231/40699|совпадают|
|webhook.disconnect|—|1227/40698|—|
|webhook.disconnectid|—|1228/40715|—|
|webhook.drives|—|1225/44084|—|
|webhook.enabled|—|1214/40207|—|
|webhook.graph|—|1229/45509|—|
|webhook.graphurl|—|1230/44723|—|
|webhook.interval|—|1216|—|
|webhook.items|—|1220/44162|—|
|webhook.key|652/8062|1232/40699|совпадают|
|webhook.natro|650/46449|—|—|
|webhook.nectars|—|1218/43982|—|
|webhook.planters|—|1219/44015|—|
|webhook.questdone|—|1222/40530|—|
|webhook.stickers|—|1223/40208|—|
|webhook.url|—|1215/40209|—|

### Указатель интерфейсов

Виды контролов и номера строк для буквальных первых аргументов Add… и createUi… в основных UI-блоках. Статические подписи и разделители исключены. Повтор одной надписи возможен в разных разделах. Конкатенации представлены только префиксом. Динамические строки, вложенные редакторы и возможные переименования нельзя установить таким поиском. Совпадение надписи не доказывает общую реализацию.

|Подпись|К|А|
|---|---|---|
|ALTS|Folder 70054|—|
|API Key|TextBox 69702|TextBox 70074|
|Add Leaves Stickers|Button 68824|—|
|Add Sticker|TextBox 68755, TextBox 68810|—|
|Add Stickers In Inventory|Button 68769|—|
|Allow Convert For Cogs|Switch 69584|—|
|Allow Convert Quests|—|Toggle 69775|
|Allow Gather Interrupt|Switch 68481|—|
|Allowed Badges|Dropdown 67848|Dropdown 67361|
|Allowed Bees To RJ|Dropdown 68140|—|
|Allowed Boosters|Dropdown 68620|—|
|Allowed Duped Tokens|Dropdown 67586|—|
|Allowed Fields|Dropdown 67643, Dropdown 67670, Dropdown 67709, Dropdown 67841, Dropdown 67845, Dropdown 68317, Dropdown 68526, Dropdown 68694|Dropdown 67185, Dropdown 67195, Dropdown 67302, Dropdown 67350, Dropdown 68102, Dropdown 68390, Dropdown 68511, Dropdown 68679|
|Allowed Planters|Dropdown 68087, Dropdown 68316|Dropdown 68097|
|Allowed Slots|Slider 69095|Slider 68923|
|Always keep old|Switch 69670|—|
|Amount|TextBox 68703|—|
|Amount Of Conversions|Slider 68489|—|
|Amount To Plant|TextBox 67677|TextBox 67227|
|Amount To Purchase|—|Slider 69472, Slider 69477|
|Amulet Settings|Folder 69464|Folder 69853|
|Anonymous Mode|Switch 70129|—|
|Ant Amulet|AmuletModal 67982|—|
|Ant Challenge|Folder 67861|Folder 67601|
|Anti Lag|Folder 70117, Switch 70845|Folder 70762, Toggle 71239|
|Auto Activate|Switch 68525|Toggle 68508|
|Auto Ant Amulet|Switch 67980|Toggle 67605|
|Auto Ant Challenge|Switch 67978|Toggle 67603|
|Auto Ant Pass Dispenser|Switch 68656|—|
|Auto Avoid Mobs|Switch 67932|Toggle 67491|
|Auto Bee Bear|Switch 68104|Toggle 67755|
|Auto Blender|Folder 68635, Switch 68636|—|
|Auto Blueberry Dispenser|Switch 68651|—|
|Auto Boosters|Switch 68542, Switch 69450|Toggle 68380, Toggle 69733|
|Auto Buy Ant Pass|Switch 67979|Toggle 67604|
|Auto Buy Beequips|Switch 69070|Toggle 68916|
|Auto Buy Drives|Switch 69498|—|
|Auto Buy Robo Pass|Switch 69512|Toggle 69708|
|Auto Buy Treats|—|Toggle 69612|
|Auto Claim Badges|Switch 67847|Toggle 67371|
|Auto Claim Finished Items|Switch 68637|—|
|Auto Claim Quests|Dropdown 68051|—|
|Auto Coconut Dispenser|Switch 68655|—|
|Auto Cog Amulet|Switch 69669|Toggle 69855|
|Auto Collect Hidden Stickers|Switch 68865|—|
|Auto Complete Quests|—|Toggle 67626|
|Auto Delete Beequips|Switch 69096|Toggle 68947|
|Auto Delete Stickers|Switch 68795|—|
|Auto Demon Mask|Switch 67865|Toggle 67399|
|Auto Dig|Switch 67372|Toggle 66847|
|Auto Discard Stickers|—|Toggle 68789|
|Auto Donate Cloud Vials|Switch 67954|Toggle 67571|
|Auto Equip Mask|—|Toggle 69806|
|Auto Equip Tool|—|Toggle 69835|
|Auto Extreme Memory Match|Switch 68686|—|
|Auto Gifted Basic Bee|Switch 69347|Toggle 69468|
|Auto Glitter|Switch 68632|—|
|Auto Glue Dispenser|Switch 68659|—|
|Auto Guiding Star|Switch 67642|—|
|Auto Gummy Beacon|Switch 68521|Toggle 68507|
|Auto Gummy Bear|Switch 68105|Toggle 67756|
|Auto Gummy Star|Switch 67397|Toggle 66890|
|Auto Harvest|Switch 68251|Toggle 67991|
|Auto Homepage|—|Toggle 69770|
|Auto Honey Dispenser|Switch 68652|—|
|Auto Honey Mask For Balloon|Switch 67624|Toggle 67122|
|Auto Honey Mask For Honey Wreath|Switch 67628|Toggle 67126|
|Auto Keep Old|Switch 67930, Switch 67981, Switch 67989, Switch 68000|Toggle 67486, Toggle 67606, Toggle 67613, Toggle 69856|
|Auto Kill Aphid|Switch 67933|Toggle 67492|
|Auto Kill Coconut Crab|Switch 67957|Toggle 67580|
|Auto Kill Commando Chick|Switch 67983|—|
|Auto Kill King Beetle|Switch 67928|Toggle 67484|
|Auto Kill Ladybug|Switch 67934|—|
|Auto Kill Mantis|Switch 67937|—|
|Auto Kill Mondo Chick|Switch 67972|Toggle 67589|
|Auto Kill Rhino Beetle|Switch 67935|—|
|Auto Kill Scorpion|Switch 67938|—|
|Auto Kill Spider|Switch 67936|—|
|Auto Kill Tunnel Bear|Switch 67927|Toggle 67483|
|Auto Kill Vicious Bee|Switch 67940|Toggle 67540|
|Auto Kill Werewolf|Switch 67939|—|
|Auto Kill Windy Bee|Switch 67945|Toggle 67560|
|Auto King Beetle Amulet|Switch 67929|Toggle 67485|
|Auto Level Up Hive|—|Toggle 69611|
|Auto Line Up X-Flame|Switch 67396|—|
|Auto Line Up X-Flame (When >= 18)|—|Toggle 66877|
|Auto Materials|—|Toggle 68767|
|Auto Mega Memory Match|Switch 68684|—|
|Auto Memory Match|Switch 68683|—|
|Auto Monthly Rewards|Switch 68384|Toggle 68219|
|Auto Moon Amulet|Folder 69226, Switch 69228|Folder 69399, Toggle 69401|
|Auto Mutations|Switch 69369|—|
|Auto Nectar Condenser|Switch 69224|Toggle 69366|
|Auto Night Memory Match|Switch 68685|—|
|Auto Oil|Switch 67971|Toggle 67585|
|Auto Plant|Switch 68252|Toggle 67992|
|Auto Plant Sprouts|Switch 67672|Toggle 67219|
|Auto Planters|Switch 68163|Toggle 67883|
|Auto Pop Star|Switch 67389|Toggle 66885|
|Auto Progression|Switch 68889|Toggle 68855|
|Auto Quest|Switch 68029|—|
|Auto RBC|Switch 69444|Toggle 69647|
|Auto Rejoin|Switch 70193|Toggle 70748|
|Auto Robo Party|Switch 68007|—|
|Auto Robo Pass Dispenser|Switch 68657|—|
|Auto Royal Jelly|Switch 69321|—|
|Auto Royal Jelly Dispenser|Switch 68658|—|
|Auto Scorching Star|Switch 67391|Toggle 66869|
|Auto Shell Amulet|Switch 67988|Toggle 67612|
|Auto Snowbear|Switch 68005|—|
|Auto Spawn|Switch 67996|—|
|Auto Spawn Robo Party|Switch 68011|—|
|Auto Sprinkler|Switch 67353|Toggle 66844|
|Auto Star Amulet|Folder 69251, Switch 69253|Folder 69407, Toggle 69409|
|Auto Star Saw|Switch 67893|Toggle 67413|
|Auto Stick Bug|Switch 67992, Switch 68106|Toggle 67757|
|Auto Stick Bug Amulet|Switch 67999|—|
|Auto Sticker Printer|Switch 68850|Toggle 68791|
|Auto Sticker Stack|Switch 68739|—|
|Auto Sticker Stacker|—|Toggle 68780, Toggle 69740|
|Auto Stingers|Switch 67880|Toggle 67406|
|Auto Strawberry Dispenser|Switch 68653|—|
|Auto Toys|Switch 68479|Toggle 68297|
|Auto Treat Dispenser|Switch 68654|—|
|Auto Use Materials|Switch 68722, Switch 69557|Toggle 69726|
|Auto Wind Shrine|Switch 68692|Toggle 68666|
|Auto Winter Memory Match|Switch 68689|Toggle 68653|
|Autofarm|Switch 67344|Toggle 66839|
|Autoload For Username|TextBox 69904|—|
|Badges|Folder 67309|Folder 67358|
|Bee Priorities|Folder 69446, Switch 69487|—|
|Bee Types|Dropdown 69344, Dropdown 69406|Dropdown 69523, Dropdown 69606|
|Beequips To Buy|Modal 69072|—|
|Beesmas|Folder 68004, Folder 68468|Folder 68426|
|Best Blue Field|Dropdown 68053, Dropdown 69578|Dropdown 67667, Dropdown 69754|
|Best Blue Mask|—|Dropdown 69826|
|Best Blue Tool|—|Dropdown 69839|
|Best Red Field|Dropdown 68054, Dropdown 69579|Dropdown 67671, Dropdown 69758|
|Best Red Mask|—|Dropdown 69829|
|Best Red Tool|—|Dropdown 69842|
|Best White Field|Dropdown 68055, Dropdown 69580|Dropdown 67676, Dropdown 69762|
|Best White Mask|—|Dropdown 69832|
|Best White Tool|—|Dropdown 69845|
|Bitterberry Feed Amount|Slider 69405|—|
|Blacklisted Items|Dropdown 68675|—|
|Blue Fields|Dropdown 68595|—|
|BlueHive|Folder 70052|—|
|Boost Assist|—|Folder 71388|
|Boosters|Folder 68471|Folder 68378|
|Boss Timers|Folder 67854|Folder 67419|
|Bosses|Folder 67855|Folder 67472|
|Buy All At Once|—|Toggle 69481, Toggle 69613|
|Buy Cog Upgrades|—|Toggle 69792|
|Buy Custom Upgrades|—|Toggle 69797|
|Buy configured upgrades|Switch 69591|—|
|Buy income upgrades|Switch 69590|—|
|Caustic Wax Planters|Dropdown 68402|—|
|Change Field (Alt)|—|Toggle 66911|
|Change Field During Combo (Alt)|Switch 67408|—|
|Check Favour|Button 68714|Button 68755|
|Check Gingerbread House|—|Button 68472|
|Choose Highest Cog Quest|Switch 69583|Toggle 69774|
|Clear All Field Checks|Button 68602|—|
|Coconut Crab|Folder 67859|Folder 67578|
|Coconuts|—|Toggle 70245|
|Cog Amulet|AmuletModal 69671|—|
|Collect Festive Blessing|Switch 67631|Toggle 67155|
|Collect Loot|Switch 67995|—|
|Collect Mondo Chick Loot|Switch 67973|Toggle 67590|
|Collect Tokens|Switch 67673|Toggle 67226|
|Combat|Folder 67853|Folder 67397|
|Combo Coconuts|—|Toggle 70242|
|Commando Chick|Folder 67863|—|
|Configure Delete|Modal 69098|—|
|Configure Drives|Modal 69504|—|
|Configure Materials|Modal 68724, Modal 69574|—|
|Configure Mutations|Modal 69414|—|
|Configure Upgrades|Modal 69595|—|
|Convert Balloon At (blessing minutes)|Slider 67595|Slider 67072|
|Convert Balloon When Bag Full|Switch 67633|Toggle 67151|
|Convert Balloon When Bag Full + 6x Bubble Bloat|Switch 67634|—|
|Convert Hive Balloon|Switch 67594|Toggle 67070|
|Convert Honey|Switch 67592|Toggle 67066|
|Convert Honey At|Slider 67593|Slider 67067|
|Convert Only When In Field|Switch 67632|Toggle 67156|
|Convert Settings|Folder 67302|Folder 67064|
|Copy Discord|—|Button 70649|
|Copy Link|Button 69709|Button 70087|
|Craft Items|Switch 68082|Toggle 67706|
|Create Config|Dropdown 69987|—|
|Credits|—|Folder 70644|
|Cycle|Folder 68358|Folder 68179|
|Daily Reward Only|—|Toggle 67541|
|Dapper Bear Shop|Folder 69069|Folder 68914|
|Dashboard|—|Folder 70067|
|Dashboard Settings|Folder 69677|—|
|Day Only|—|Toggle 67220|
|Debug|Folder 70116|Folder 70670|
|Default Mask|Dropdown 67625|—|
|Delete Config|Button 69957|Button 70365|
|Delete Pattern|TextBox 67751|—|
|Demon Mask Whitelist|Dropdown 67867|Dropdown 67403|
|Demon Mask rounds|Dropdown 69523|—|
|Destroy Balloons|Switch 70449|Toggle 70808|
|Destroy Decorations|Switch 70493|Toggle 70869|
|Destroy Textures|Switch 70461|Toggle 70817|
|Destroy Totems|Switch 67994|—|
|Detected Features|Folder 70127|Folder 71275|
|Dice type|Dropdown 69454|—|
|Disable 3D Rendering|Switch 70802|Toggle 71197|
|Disable RBC When Reached Round|—|Toggle 69702|
|Disconnect Ping ID|—|TextBox 70021|
|Dispensers|Folder 68472|Folder 68518|
|Do Duped Tokens|Switch 68074|Toggle 67702|
|Do Memory Match|Switch 68080|Toggle 67704|
|Do Wind Shrine|Switch 68079|Toggle 67703|
|Do Xmas Quests|Switch 68059|Toggle 67686|
|Don't Harvest Smoking|Switch 68258, Switch 68283, Switch 68370|Toggle 67998, Toggle 68038, Toggle 68193|
|Dynamic Walk Speed|Switch 69856|—|
|EarlyGame|Folder 70051|—|
|Egg Types|Dropdown 68852|—|
|Enable Dashboard|—|Toggle 70069|
|Enable Recommended|Button 70868|—|
|Enable Walk Speed|Switch 69820|Toggle 70214|
|Enable Webhook|—|Toggle 69873|
|Enabled|Switch 69680|Toggle 70042, Toggle 71390|
|Enter craft quantity|TextBox 68645|—|
|Equipment Settings|—|Folder 69804|
|Export Config To Clipboard|Button 69937|Button 70341|
|Export Pattern|Button 67763|—|
|Export Route|Button 69042|Button 68898|
|Face Balloons During Tidal Surge|Switch 67779|Toggle 67251|
|Face Blooms|Switch 67797|Toggle 67261|
|Face Bubbles|Switch 67789|Toggle 67259|
|Face Center|Switch 67802|Toggle 67265|
|Face Fires|Switch 67806|Toggle 67266|
|Face Golden Balloons During Tidal Surge|Switch 67784|Toggle 67255|
|Face Golden Bubbles|Switch 67793|Toggle 67260|
|Face Method|Dropdown 67813|Dropdown 67272|
|Face Settings|Folder 67306|Folder 67249|
|Farm|Switch 68328|Toggle 68124|
|Farm Ants|Switch 68066|Toggle 67693|
|Farm Baby Love|—|Toggle 67480|
|Farm Badges|Switch 67846|Toggle 67360|
|Farm Blooms|Switch 67399, Switch 68072|Toggle 66891|
|Farm Bubbles|Switch 67404|Toggle 66896|
|Farm Caustic Wax|Switch 68400|Toggle 68244|
|Farm CocoCombo|Folder 67301|—|
|Farm Coconuts|Switch 67405|Toggle 66901|
|Farm Combo Coconuts|Switch 67406|Toggle 66906, Toggle 71462|
|Farm Duped Tokens|Switch 67410|Toggle 66918|
|Farm Fireflies|Switch 67420|—|
|Farm Fires|Switch 67416|Toggle 66924|
|Farm Fuzz Bombs|Switch 67424|Toggle 66929|
|Farm Goo|Switch 68063|Toggle 67691|
|Farm Guiding Star|—|Toggle 67173|
|Farm In Field|Switch 68255, Switch 68282|Toggle 67995, Toggle 68037|
|Farm Leaves|Switch 67426|Toggle 66930|
|Farm Marks|Switch 67430|Toggle 66931|
|Farm Meteor Showers|Switch 67434|—|
|Farm Mobs|Switch 68064|Toggle 67692|
|Farm Multiple Fields|Switch 70166|Toggle 70718|
|Farm Near Blooms|—|Toggle 67699|
|Farm Near Position|Switch 67510|—|
|Farm Petals|Switch 67403|Toggle 66895, Toggle 67698|
|Farm Pollen|Switch 68062|Toggle 67690|
|Farm Precise|Switch 67436|Toggle 66935|
|Farm Precise Mark|Switch 67440|Toggle 66940|
|Farm Puffshrooms|Switch 67816, Switch 68071|Toggle 67285, Toggle 67697|
|Farm Puppy Ball|Switch 67478|—|
|Farm Rage Tokens|Switch 68070|Toggle 67696|
|Farm Settings|Folder 67300|Folder 66867|
|Farm Showers|Switch 67497|Toggle 66951, Toggle 71463|
|Farm Sprouts|Switch 67645|Toggle 67194|
|Farm Super Smoothie|Switch 68385|—|
|Farm Swirled Wax|Switch 68386|Toggle 68220|
|Farm Triangulate|Switch 67498|—|
|Farm Under Balloons|Switch 67504|Toggle 66957|
|Farm Under Clouds|Switch 67500|Toggle 66956|
|Farm Winds|Switch 68693|Toggle 68678|
|Farm With Shift Lock|Switch 67812|Toggle 67271|
|Farming|Folder 67299|Folder 66815|
|Fast Coconut Tween|Switch 71042|Toggle 71295|
|Fast Combo Coconut Tween|—|Toggle 71308|
|Fast Shower Tween|Switch 71032|Toggle 71282|
|Fast Tween To Rares|Switch 71052|—|
|Feed Amount|—|Slider 69603|
|Feed Bees|Switch 68135|Toggle 67840|
|Feed Neonberry|Switch 69393|—|
|Feed Settings|Folder 68028|Folder 67838|
|Feed Type|Dropdown 69395|—|
|Field|Dropdown 67311, Dropdown 68263, Dropdown 68377|Dropdown 68010, Dropdown 68204|
|Field 1|Dropdown 68260|Dropdown 66825, Dropdown 68003|
|Field 2|Dropdown 67319|Dropdown 66828|
|Field 3|Dropdown 67330|Dropdown 66832|
|Field Farming|Folder 66932|—|
|Field Interval (minutes)|Slider 67340|Slider 66836|
|Field Position|Dropdown 67511|—|
|First Booster Round|Slider 69452|—|
|First Stack Round|Slider 69460|—|
|Follow Player|Folder 67308, Dropdown 67844|Folder 67314|
|Gather Interrupt Whitelist|Dropdown 68490|—|
|Gifted Vicious Only|Switch 67941|Toggle 67544|
|Glitter Interval (Minutes)|Slider 68633|—|
|Golden Cogmower windows|Dropdown 69525|—|
|Goo Method|Dropdown 68056, Dropdown 69581|Dropdown 67680, Dropdown 69766|
|Graph Settings|—|Folder 70040|
|Guiding Star Settings|Folder 67303|Folder 67171|
|Gummy Beacon|Folder 68469|Folder 68505|
|Hand off after round|Switch 69509|—|
|Harvest After Time|Switch 68268, Switch 68320, Switch 68368|Toggle 68022, Toggle 68112, Toggle 68188|
|Harvest At|Slider 68267, Slider 68319, Slider 68367|Slider 68019, Slider 68109, Slider 68185|
|Harvest At Percentage|Switch 68266, Switch 68318, Switch 68366|Toggle 68018, Toggle 68108, Toggle 68184|
|Help Alt|Switch 67986|—|
|Hide BSS UI|Switch 70841|Toggle 71236|
|Hide Bees|Switch 70426|Toggle 70773|
|Hide Blooms|—|Toggle 70771|
|Hide Duped Tokens|Switch 70314|Toggle 70770|
|Hide Flowers|Switch 70439|Toggle 70793|
|Hide Marks|Switch 70381|Toggle 70772|
|Hide Other Players|Switch 70821|Toggle 71212|
|Hide Particles|Switch 70251|Toggle 70768|
|Hide Precise Targets|Switch 70287|Toggle 70769|
|Hide Tokens|Switch 70206|Toggle 70764|
|High Level Priority|Switch 67835|Toggle 67286|
|Hive|Folder 69280|Folder 69429|
|Home|—|Folder 66784|
|Ignore Daily If Gifted|—|Toggle 67547|
|Ignore Field Degradation|Switch 68284|Toggle 68039|
|Ignore Honey Tokens|Switch 67509|Toggle 66961|
|Import Config|TextBox 70012|—|
|Import Pattern|TextBox 67711|—|
|Import Route (JSON)|TextBox 68999|—|
|Instant Convert|Switch 67612|Toggle 67101|
|Instant Convert Type|Dropdown 67623|Dropdown 67118|
|Item Name|TextBox 68696|—|
|Item To Craft|Dropdown 68638|—|
|Kill Gold Cogmowers|Switch 69524|Toggle 69722|
|Kill Method|Dropdown 67960, Dropdown 67984|Dropdown 67581|
|King Beetle Amulet|AmuletModal 67931|—|
|Last round to finish|Slider 69510|—|
|Level Up Bees|Switch 68136|Toggle 67841|
|Load Config|Button 69975|Button 70381|
|Main Quest Toggles|Folder 68026|Folder 67752|
|Maintain 100x Blessing|Switch 67836|Toggle 67287|
|Maintain 10x Precision|—|Toggle 69712|
|Maintain Cool Breeze When Converting|Switch 67637|Toggle 67159|
|Maintain Nymph Blessing|Switch 67998|—|
|Manage Discard Stickers|Dropdown 68798|—|
|Manage Stacker Stickers|Dropdown 68743|—|
|Materials|Folder 68475|Folder 68765|
|Max Daily Kills|—|Slider 67568|
|Max Level|Slider 67943, Slider 67956|Slider 67553, Slider 67564|
|Max Speed Outside Of Field|—|Toggle 70239|
|Maximum Combo Amount|Slider 67407|Slider 66914|
|Maximum Level|Slider 67838|Slider 67291|
|Maximum Rerolls|Slider 69519, Slider 69593|Slider 69719, Slider 69794|
|Maximum Round|—|Slider 69723|
|Maximum Round For Cog Quest|Slider 69585|Slider 69778|
|Maximum Scorching Score|Slider 67395|Slider 66874|
|Maximum Walk Speed|—|Slider 70254|
|Memory Match|Folder 68473|Folder 68600|
|Method|Dropdown 68165|—|
|Min Amount To Donate|—|Slider 67574|
|Min Level|Slider 67942, Slider 67955|Slider 67550, Slider 67561|
|Min Time Left To Roll Dice|—|Slider 68421|
|Minimum (hours)|Slider 68340|—|
|Minimum Field Boost To Farm|Slider 68628|Slider 68415|
|Minimum Level|Slider 67837|Slider 67288, Slider 69771|
|Minimum Rarity|Dropdown 67840|Dropdown 67297|
|Minimum Round|Slider 69516|Slider 69705, Slider 69715, Slider 69737, Slider 69744, Slider 69807, Slider 69836|
|Minimum Round For Reroll|Slider 69587|Slider 69782|
|Minimum Scorching Tokens To Line Up|—|Slider 66882|
|Minimum Time (seconds)|Slider 67839|Slider 67294|
|Minimum Time Left To Farm Precise (secs)|Slider 67476|—|
|Miscellaneous|Folder 68470|Folder 68333|
|Mobile Toggle Button|—|Toggle 70739|
|Mobs To Kill|Dropdown 68013|—|
|Mondo Chick|Folder 67860|Folder 67587|
|Monsters|Folder 67856|Folder 67489|
|Monthly Rewards|Folder 68381|Folder 68216|
|Moon Amulet|AmuletModal 69250|—|
|Movement|Folder 69733, Dropdown 69740|Folder 70104|
|Natro Patterns|Folder 67305|—|
|Nectar|Folder 68272|Folder 68033|
|Nectar Condenser|Folder 69223|Folder 69364|
|Nectars|Dropdown 69225|—|
|Night Only|—|Toggle 67223|
|Only Hide Honey Tokens|—|Toggle 70765|
|Only Use Boosters During RBC|—|Toggle 69734|
|Only Use Stacker During RBC|—|Toggle 69741|
|Overview|Folder 67092|—|
|Pattern|Dropdown 67698|—|
|Pattern Start|Dropdown 67707|—|
|Place Sprinkler Only|—|Toggle 67355|
|Plant During Day Only|Switch 67674|—|
|Plant During Night Only|Switch 67675|—|
|Plant Planters|Switch 68085|Toggle 67710|
|Planter|Folder 68243, Dropdown 68259, Dropdown 68376|Folder 67987, Dropdown 67999, Dropdown 68200|
|Planter Timers|Folder 68159|Folder 67936|
|Planters|Folder 68158|Folder 67881|
|Prepare 10x Precision|Switch 69515|—|
|Prepare Sticker Stack|Switch 69458|—|
|Prepare To Kill Mondo Chick|Switch 67975|Toggle 67595|
|Preset|Dropdown 68286, Dropdown 69445|Dropdown 69678|
|Print Timers|Button 68413|Button 68268|
|Prioritise Bears|—|Toggle 67737|
|Prioritise Xmas Quests|—|Toggle 67687|
|Priority|Dropdown 67849, Slider 68334|Dropdown 67366|
|Priority Fields|Dropdown 67842|Dropdown 67308|
|Priority Tokens|Dropdown 67562|—|
|Progression|Folder 68885|Folder 68851|
|Puffshrooms|Folder 67307|Folder 67283|
|Predict Puffshroom Spawns (Experimental)|Switch 66826|—|
|Purchase Basic Eggs|—|Toggle 69471|
|Purchase Cooldown (mins)|Slider 69513|Slider 69709|
|Purchase Royal Jelly|—|Toggle 69476|
|Purchase Treats To Level Up|Switch 68137|Toggle 67842|
|Quest Settings|Folder 68025, Folder 69462|Folder 67664, Folder 69752|
|Quests|Folder 68024|Folder 67624|
|Quit After Round|Switch 69508|—|
|Quit When Reached Round|—|Toggle 69701|
|Rares List|Dropdown 71091|—|
|Red Fields|Dropdown 68596|—|
|RedHive|Folder 70053|—|
|Refresh Available Rolls|—|Button 69417|
|Refresh Flames|Switch 67811|Toggle 67267|
|Refresh Honey|—|Button 69618|
|Rename Config|TextBox 69913|—|
|Repeatable Quest Toggles|Folder 68027|Folder 67801|
|Require Boosts For Smiley|—|Toggle 66922|
|Require Field Booster|Switch 68546|Toggle 68387|
|Require Max Bubble Bloat|—|Toggle 67152|
|Reroll After Buying|Switch 69592|Toggle 69793|
|Reroll Bees For Digital|Switch 69518|Toggle 69718|
|Reroll If Hive Color Not Met|Switch 69586|Toggle 69781|
|Reserve Stack for RBC|Switch 69459|—|
|Reserve boosters for RBC|Switch 69451|—|
|Reset Field Stats|Button 66939|—|
|Reset Route|Button 69057|Button 68902|
|Reset Timers|Button 68492|—|
|Reset When Converting|Switch 67641|Toggle 67163|
|Respawn When Shell|Switch 67985|—|
|Robo Bear Challenge|Folder 69442|Folder 69644|
|Roll Double Passive|Switch 69275|Toggle 69413|
|Run without autofarm|Switch 70937|—|
|Select Position|BeeModal 69281|—|
|Selected Config|Dropdown 69888|Dropdown 70284|
|Send Balloon Pollen|—|Toggle 69928|
|Send Beequips|—|Toggle 69957|
|Send Console|—|Toggle 69932|
|Send Dapper Bear Shop|—|Toggle 70019|
|Send Digital Bee Drives|—|Toggle 70018|
|Send Disconnect|—|Toggle 70020|
|Send Items|—|Toggle 69931|
|Send Nectars|—|Toggle 69929|
|Send Planters|—|Toggle 69930|
|Send Quest Done|—|Toggle 69933|
|Send Stickers|—|Toggle 69934|
|Send Test|—|Button 69921, Button 70059|
|Settings|Folder 69734|Folder 70278|
|Share Jelly Beans|Switch 68081|Toggle 67705|
|Shell Amulet|AmuletModal 67990|—|
|Shift Lock Direction|Dropdown 67814|Dropdown 67276|
|Show Atlas Console|Switch 70186|Toggle 70742|
|Show Blender Messages|Switch 68890|—|
|Show Real Potential|Switch 69142|Toggle 69296|
|Show Wax Predictor|—|Toggle 69361|
|Showers|—|Toggle 70248|
|Smart Walk Speed|—|Toggle 70230|
|Smiley Token Wait Duration (secs)|Slider 67414|—|
|Sprinkler Position|Dropdown 67708|Dropdown 67052|
|Sprout Rarity|Dropdown 67671|—|
|Sprout Settings|Folder 67304|Folder 67192|
|Stack Method|Dropdown 68740|—|
|Stand In Mark To Build Scorching Boost Tokens|—|Toggle 66948|
|Stand In Precise Crosshair|Switch 67599|Toggle 67079|
|Stand In Precise Crosshair At|Slider 67603|Slider 67085|
|Star Amulet|AmuletModal 69276|—|
|Star Saw Whitelist|Dropdown 67895|Dropdown 67414|
|Stick Bug Amulet|AmuletModal 68001|—|
|Stick Bug Challenge|Folder 67991|—|
|Stickers|Folder 68476|Folder 68777|
|Stingers Whitelist|Dropdown 67882|Dropdown 67407|
|Stop Everything|Switch 67156|Toggle 66791|
|Stop Farming Degraded Loot|—|Toggle 67567|
|Stop On Any Gifted|Switch 69343|Toggle 69522|
|Stop On Bee Rarity|Dropdown 69345|—|
|Stump Snail|Folder 67862|Folder 67609|
|Swirled Wax Planters|Dropdown 68388|—|
|Target Level|—|Slider 69614|
|Teleport To Rares|—|Toggle 71321|
|Time Before Spawning (seconds)|Slider 67976|Slider 67597|
|Time To Harvest (hours)|Slider 68269, Slider 68321, Slider 68369|Slider 68024, Slider 68113, Slider 68190|
|Time To Kill Mondo Chick At (minutes)|Slider 67974|Slider 67592|
|Time To Wait (seconds)|Slider 67597|Slider 67076|
|Toys|Folder 68467, Folder 69448|Folder 68295, Folder 69731|
|Track Mobs|Switch 69527|—|
|Track Precise|Switch 67444|—|
|Train Stump Snail|Switch 67987|Toggle 67611|
|Tween In Circle|Switch 67993|—|
|Tween Speed|Slider 69867|—|
|Upgrade Settings|Folder 69463|Folder 69790|
|Use Coconut At Percentage|Slider 67605|Slider 67089|
|Use Coconut To Convert|Switch 67604|Toggle 67088|
|Use Dice|Switch 69453|—|
|Use Enzymes For Converting Balloon|Switch 67640|Toggle 67162|
|Use Glitter|Switch 69455|—|
|Use Items|—|Toggle 67707|
|Use Jump Shortcuts|Switch 69804|Toggle 70188|
|Use Neonberry|—|Toggle 69580|
|Use Pattern|Switch 67697|—|
|Use Red Cannon|Switch 69800|Toggle 70166|
|Use Royal Jelly|Switch 68138|Toggle 67843|
|Use Snowflake At Percentage|Slider 67609|Slider 67096|
|Use Snowflake To Convert|Switch 67608|Toggle 67094|
|Use Tickets|Switch 67997|—|
|Use Tickets If No Sticker|—|Toggle 68787|
|Use Tools|Switch 68084|Toggle 67709|
|Use Toys|Switch 68083|Toggle 67708|
|User Interface|—|Folder 70513|
|Vicious Bee|Folder 67857|Folder 67538|
|Wait Before Converting|Switch 67596|Toggle 67075|
|Wait For Baby Love|Switch 67926|Toggle 67479|
|Walk Speed|Slider 69864|Slider 70251|
|Walk Speed Multiplier|Slider 69865|—|
|Wanted Field Boost|Slider 68629, Slider 69456|Slider 68418|
|Webhook|—|Folder 69871|
|Webhook Settings|—|Folder 69926|
|Webhook URL|—|TextBox 69885, TextBox 70045|
|White Fields|Dropdown 68597|—|
|Wind Shrine|Folder 68474|Folder 68664|
|Windy Bee|Folder 67858|Folder 67557|

### Именованные регистрации R6

Для проверки покрытия архитектурных групп. Регистрация сама по себе не подтверждает вызов. В К эквивалентного реестра задач не найдено.

graphstatus1 (46183), menus (46708), rbc (46938), hive (48290), amulet (48494), crab (48843), tunnelbear (49122), kingbeetle (49426), rare (49486), boostersmaintain (50419), mondo (50553), vicious (50692), sprouts (51133), puffshrooms (51676), interrupt (51740), mobs (52336), planters (53457), claimquests (53546), progression (54497), hiddenstickers (54686), questspriority (54778), antchallenge (55164), toys (55923), dappershop (56085), nectarcondenser (56257), stacker (56304), windshrine (56557), rbcstart (56611), combococonutfield (56812), follow (56870), boostedfield (56939), fieldwinds (56984), guiding (57028), gummybeacon (57084), stumpsnail (57164), planterfield (57207), quests (57263), badges (57640), setfield (57687), movetofield (58316), avoidmondo (58435), avoidsnail (58467), avoidvicious (58537), avoidaphid (58596), graphstatus2 (58634), avoidmobs (58844), materials (58987), xflame (58988), preciseavoid (59231), precisemaintain (59355), precise (59588), dupedsmiley (59727), dupedbear (59924), petals (60180), dupedtokens (60226), tokenlink (60564), prioritytoken (60603), clouds (60718), fuzzbombs (60847), bubbles (60894), flames (60963), token (61218), leaves (61551), flower (61655).
