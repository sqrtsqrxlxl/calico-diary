// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get widgetNoDaymarksYet => '还没有记录';

  @override
  String get commonCancel => '取消';

  @override
  String get widgetOpenDaymark => '打开 Daymark';

  @override
  String get widgetChooseDaymarks => '选择记录';

  @override
  String get widgetChooseADaymark => '选择一条记录';

  @override
  String get commonSave => '保存';

  @override
  String widgetSelectedPosition({required int n}) {
    return '已选，第 $n 项';
  }

  @override
  String get widgetCannotReadTheFileOpenCalico => '无法读取文件。请打开 calico 检查。';

  @override
  String get widgetChooseAnotherDaymark => '改选其他记录';

  @override
  String get widgetChooseOtherDaymarks => '重新选择记录';

  @override
  String get widgetFolderPickerAlreadyOpen => '文件夹选择窗口已打开';

  @override
  String get widgetPicturePickerAlreadyOpen => '图片选择窗口已打开';

  @override
  String get widgetInternalStorage => '内部存储/';

  @override
  String get widgetFolderIsNotEmpty => '文件夹不为空';

  @override
  String widgetCouldNotRemove({required String name}) {
    return '无法移除「$name」';
  }

  @override
  String get widgetDataFolderUnavailable => '数据文件夹不可用';

  @override
  String get widgetThatPictureCouldNotBeRead => '无法读取这张图片。';

  @override
  String get widgetThatPictureIsTooLarge => '图片过大。';

  @override
  String get widgetNoQuotesYetTheFirstLine => '暂无名言';

  @override
  String get tasksMyDay => '我的一天';

  @override
  String get widgetOpenMochaListInCalicoOnceTo => '请先打开一次 MochaList。';

  @override
  String get widgetMochaListFileNotFound => '找不到 MochaList 文件。';

  @override
  String get widgetOpenPlainTasksInCalicoOnce => '请先打开一次 Plain Tasks。';

  @override
  String get widgetTasksFileNotFound => '找不到任务文件。';

  @override
  String widgetOutOf5Stars({required String rating}) {
    return '评分 $rating 星，满分 5 星';
  }

  @override
  String get widgetMyList => '我的清单';

  @override
  String get widgetUntitled => '未命名';

  @override
  String widgetNothingInYetTapToAdd({required String name}) {
    return '「$name」中暂无任务。点 + 添加。';
  }

  @override
  String get widgetNoTasksYet => '暂无任务';

  @override
  String get widgetAllDone => '全部完成 ✓';

  @override
  String get widgetYourListIsEmpty => '空清单';

  @override
  String get mediaInProgress => '进行中';

  @override
  String get mediaWishList => '心愿单';

  @override
  String get widgetNothingInProgressOrOnThe => '暂无进行中或想看的作品';

  @override
  String get widgetAddATask => '添加任务';

  @override
  String get widgetTasksFirstOpen => '请先在 calico 里打开一次 Plain Tasks。';

  @override
  String get widgetTheTasksFileCouldNotBe => '无法读取任务文件。请打开 calico 检查。';

  @override
  String get widgetNewTask => '新任务';

  @override
  String widgetAddTo({required String folder}) {
    return '添加到「$folder」';
  }

  @override
  String get widgetWhatNeedsDoing => '任务名称';

  @override
  String get widgetCouldNotAddTheTaskOpen => '未能添加任务。请打开 calico 检查文件。';

  @override
  String get commonAdd => '添加';

  @override
  String get widgetShowOnTheWidget => '在小组件中显示';

  @override
  String get widgetAListOrAFolderInside => '清单或其中的文件夹';

  @override
  String get widgetThisFileHasNoListsYet => '此文件中没有清单。';

  @override
  String get commonClose => '关闭';

  @override
  String get commonClear => '清除';

  @override
  String get kronoDataFileUnavailable => '数据文件不可用';

  @override
  String get commonUndo => '撤销';

  @override
  String get commonDataFolder => '数据文件夹';

  @override
  String get kronoKronoblokSettings => 'Kronoblok 设置';

  @override
  String get kronoDay => '日';

  @override
  String get kronoWeek => '周';

  @override
  String get commonTags => '标签';

  @override
  String get commonToday => '今天';

  @override
  String get kronoPreviousDay => '前一天';

  @override
  String get kronoPreviousWeek => '上一周';

  @override
  String get kronoNextDay => '后一天';

  @override
  String get kronoNextWeek => '下一周';

  @override
  String get kronoTrackedThisWeek => '本周已记录';

  @override
  String get kronoWhereTheTimeWent => '时间分配';

  @override
  String get kronoUnknownTag => '未知标签';

  @override
  String get kronoYourPalette => '调色板';

  @override
  String get commonNewTag => '新标签';

  @override
  String get kronoStarterSets => '预设标签组';

  @override
  String get kronoAddAReadyMadeGroupOf => '将预设标签添加到调色板。';

  @override
  String kronoAddedTheTags({required String name}) {
    return '已添加「$name」标签组';
  }

  @override
  String kronoArchived({required int n}) {
    return '已归档（$n）';
  }

  @override
  String get commonRestoreTag => '恢复标签';

  @override
  String get commonEnterAName => '请输入名称';

  @override
  String get kronoEnterASixDigitHexColour => '请输入六位十六进制色值';

  @override
  String get commonEditTag => '编辑标签';

  @override
  String get commonName => '名称';

  @override
  String get kronoHexColour => '十六进制色值';

  @override
  String get kronoPresets => '预设';

  @override
  String colourValue({required String hex}) {
    return '颜色 $hex';
  }

  @override
  String get commonArchive => '归档';

  @override
  String get commonDataFile => '数据文件';

  @override
  String get commonReload => '重新加载';

  @override
  String daymarkDaysSince({required String date, required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '距 $date 已有 $nString 天';
  }

  @override
  String get daymarkNoRecordYet => '尚未记录';

  @override
  String get daymarkRecordNow => '记录一次';

  @override
  String get daymarkYourDaymarkFileIsMissing => '找不到 Daymark 文件。';

  @override
  String get daymarkThatTimeIsStillToCome => '不能选择未来的时间。';

  @override
  String get commonEnterATitle => '请输入标题。';

  @override
  String get daymarkAddDaymark => '添加记录';

  @override
  String get daymarkEditDaymark => '编辑记录';

  @override
  String get daymarkCountDays => '计日方式';

  @override
  String get daymarkToOrFromADate => '指定日期';

  @override
  String get daymarkSinceILastDidIt => '距上一次';

  @override
  String get commonTitle => '标题';

  @override
  String get daymarkRepeat => '重复';

  @override
  String get daymarkWhenTheDayIsOver => '当天结束后';

  @override
  String get daymarkCountTheFirstDay => '计入首日';

  @override
  String get daymarkEmoji => '表情符号';

  @override
  String get daymarkPicture => '图片';

  @override
  String get daymarkRemovePicture => '移除图片';

  @override
  String get commonColour => '颜色';

  @override
  String get daymarkNoColour => '无颜色';

  @override
  String get commonMixAColour => '自定义颜色';

  @override
  String get daymarkNeverRepeat => '不重复';

  @override
  String get daymarkMonthly => '每月';

  @override
  String get daymarkYearly => '每年';

  @override
  String get daymarkKeepCounting => '继续累计天数';

  @override
  String get daymarkDay1 => '第 1 天';

  @override
  String daymarkIncludingToday({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '含今天共 $nString 天';
  }

  @override
  String daymarkDaysLeft({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '还有 $nString 天';
  }

  @override
  String daymarkOrdinal({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '第 $nString 天';
  }

  @override
  String daymarkDaysAgo({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString 天前';
  }

  @override
  String get daymarkInvalidEntry => '记录无效';

  @override
  String get daymarkUpdateCalicoToOpenThisDaymark =>
      '当前版本不支持此 Daymark 文件。请更新应用。原文件已保留。';

  @override
  String get daymarkDuplicateIdentifiers => '标识符重复';

  @override
  String get daymarkUnsupported => '暂不支持';

  @override
  String get daymarkCannotReadTheDaymarkFileIt => '无法读取 Daymark 文件。原文件已保留。';

  @override
  String get daymarkHowManyDaysUntilThenHow => '添加日期，或记录上一次的时间。';

  @override
  String get daymarkComingUp => '即将到来';

  @override
  String get daymarkLookingBack => '已过去';

  @override
  String daymarkRecorded({required String title}) {
    return '已记录「$title」';
  }

  @override
  String get daymarkNothingArchived => '暂无归档记录';

  @override
  String get commonRestore => '恢复';

  @override
  String get daymarkDeleteDaymark => '删除这条记录？';

  @override
  String daymarkWillBeDeleted({required String title}) {
    return '将删除「$title」。';
  }

  @override
  String daymarkDeleteHistory({required int n, required String title}) {
    return '将删除「$title」及其全部 $n 条历史记录。';
  }

  @override
  String daymarkDeleted({required String title}) {
    return '已删除「$title」';
  }

  @override
  String get daymarkThisDaymarkWasDeleted => '记录已删除';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonDelete => '删除';

  @override
  String daymarkTodayIsDay({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '今天是第 $nString 天';
  }

  @override
  String daymarkDaysToday({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '已过 $nString 天';
  }

  @override
  String get daymarkNextMilestone => '下一个里程碑';

  @override
  String daymarkDay({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '第 $nString 天';
  }

  @override
  String daymarkDayCount({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString 天';
  }

  @override
  String get daymarkRepeats => '重复周期';

  @override
  String daymarkFrom({required String date}) {
    return '自 $date 起';
  }

  @override
  String get daymarkAverageInterval => '平均间隔';

  @override
  String get daymarkLongestInterval => '最长间隔';

  @override
  String get commonHistory => '历史记录';

  @override
  String get daymarkDeletedARecord => '已删除一条记录';

  @override
  String get daymarkEditRecord => '编辑记录';

  @override
  String get mediaYourMochaListDatabaseIsMissing => '找不到 MochaList 数据文件。';

  @override
  String get mediaOpenAMochaListDatabaseFirst => '请先打开 MochaList 数据文件。';

  @override
  String get mediaFinished => '已完成';

  @override
  String get mediaOnHold => '搁置';

  @override
  String get mediaDropped => '已放弃';

  @override
  String get mediaInvalidTag => '标签无效';

  @override
  String get mediaBook => '书籍';

  @override
  String get mediaPlay => '话剧';

  @override
  String get mediaStageShow => '舞台演出';

  @override
  String get mediaMusical => '音乐剧';

  @override
  String get mediaFilm => '电影';

  @override
  String get mediaAnime => '动画';

  @override
  String get mediaTVDrama => '电视剧';

  @override
  String get mediaOther => '其他';

  @override
  String get mediaUpdateCalicoToOpenThisMochaList =>
      '请更新 calico 后再打开这份 MochaList 数据。原文件已保留。';

  @override
  String get mediaInvalidOrDuplicateIdentifiers => '标识符无效或重复';

  @override
  String get mediaCannotReadMochaListDataTheFile => '无法读取 MochaList 数据。原文件已保留。';

  @override
  String get mediaDeleteEntry => '删除这部作品？';

  @override
  String mediaWillBeRemovedFromYourList({required String title}) {
    return '将从清单中移除「$title」。';
  }

  @override
  String mediaMovedTo({required String status}) {
    return '已移至「$status」';
  }

  @override
  String get commonMore => '更多';

  @override
  String get mediaAddEntry => '添加作品';

  @override
  String get mediaFindAnEntry => '搜索作品…';

  @override
  String get mediaGroupEntries => '作品分组';

  @override
  String get mediaGroupByStatus => '按状态分组';

  @override
  String get mediaGroupByTag => '按标签分组';

  @override
  String get mediaEverything => '全部';

  @override
  String get mediaNothingMatches => '没有匹配的作品';

  @override
  String get mediaSearchHelp => '换个关键词，或清除标签筛选。';

  @override
  String get mediaYourListIsEmpty => '暂无作品';

  @override
  String get mediaAddSomethingYouDLikeTo => '添加作品后可标记进度和评分。';

  @override
  String get mediaUntagged => '无标签';

  @override
  String get mediaEntryActions => '作品选项';

  @override
  String get mediaMoveTo => '移至';

  @override
  String get mediaRating => '评分';

  @override
  String get mediaUnrated => '未评分';

  @override
  String mediaOutOf5({required String rating}) {
    return '$rating 分，满分 5 分';
  }

  @override
  String get mediaEnterATitleAndChooseA => '请输入标题并选择标签。';

  @override
  String get mediaEditEntry => '编辑作品';

  @override
  String get commonTag => '标签';

  @override
  String get commonStatus => '状态';

  @override
  String get mediaRatingTapOrSlide => '评分 · 轻点或滑动';

  @override
  String mediaRating5({required String rating}) {
    return '评分 · $rating / 5';
  }

  @override
  String get mediaClearRating => '清除评分';

  @override
  String get commonNotes => '备注';

  @override
  String get commonAddTag => '添加标签';

  @override
  String get mediaTapATagToRenameIt => '点按标签可改名。已归档的标签仅保留在原有作品上。';

  @override
  String get commonArchived => '已归档';

  @override
  String get commonArchiveTag => '归档标签';

  @override
  String get commonATagWithThisNameAlready => '已有同名标签';

  @override
  String get meigenYourMeigenFileIsMissing => '找不到 Meigen 文件。';

  @override
  String get meigenALineWasSavedLessThan => '距上次发表不足一小时。当前输入已保留。';

  @override
  String meigenCopySkipped({required String name}) {
    return '有一份同步冲突副本无法读取，其中的内容未显示。文件仍保留在文件夹中：$name';
  }

  @override
  String get meigenThisLineWasDeleted => '这句名言已删除。';

  @override
  String get meigenWriteSomethingFirst => '请输入内容。';

  @override
  String get meigenKeepItToOneLine => '只能输入一行。';

  @override
  String meigenYourLineWasnTSaved({required String error}) {
    return '$error 这句名言未保存。';
  }

  @override
  String get meigenPublish => '发表名言';

  @override
  String get meigenReopenMeigenToWriteYourNext => '重新打开 Meigen 即可写下一句。';

  @override
  String meigenNextDated({required String date, required String time}) {
    return '下次可发表时间：$date $time';
  }

  @override
  String get meigenKeepItToOneLineThe => '粘贴的内容超过一行。';

  @override
  String get meigenOneLine => '输入一句话';

  @override
  String get meigenDeleteLine => '删除这句名言？';

  @override
  String get commonThisCannotBeUndone => '此操作无法撤销。';

  @override
  String tasksCouldNotReloadTheFile({required String error}) {
    return '无法重新加载文件。$error';
  }

  @override
  String tasksLineWasKeptAsTextIt({required int n}) {
    return '第 $n 行已保留为文本，未识别为任务或标题。';
  }

  @override
  String tasksLineHasAnUnrecognisedDueDate({required int n}) {
    return '第 $n 行的截止日期无法识别。';
  }

  @override
  String get tasksParentNotFound => '找不到前置任务';

  @override
  String get tasksParentReferenceIsAmbiguous => '有多个符合条件的前置任务';

  @override
  String get tasksNoParentInThisSection => '本节没有前置任务';

  @override
  String get tasksCircularDependency => '任务循环依赖';

  @override
  String tasksLine({required int n, required String warning}) {
    return '第 $n 行：$warning';
  }

  @override
  String get tasksEnterANameOnOneLine => '请输入单行名称。';

  @override
  String get tasksThereAreThreeHeadingLevels => '标题最多三级。';

  @override
  String taskCount({required int n}) {
    return '$n 项任务';
  }

  @override
  String get tasksNothingLeftToTickOff => '没有可标为完成的任务';

  @override
  String taskCompletedCount({required int n}) {
    return '已完成 $n 项任务';
  }

  @override
  String taskDeletedCount({required int n}) {
    return '已删除 $n 项任务';
  }

  @override
  String taskMoveCount({required int n}) {
    return '将 $n 项任务移至…';
  }

  @override
  String get tasksNewFolder => '新文件夹';

  @override
  String get tasksMakeOneAndMoveTheTasks => '新建文件夹并移入任务';

  @override
  String taskMovedCount({required int n, required String name}) {
    return '已将 $n 项任务移至「$name」';
  }

  @override
  String get tasksEnterANameThatNoOther => '已有同名清单。';

  @override
  String get taskInvalidFolderName => '名称限一行，不能包含等号。';

  @override
  String get tasksPutItInside => '放在';

  @override
  String get tasksNothingMakeItANewList => '单独建成新清单';

  @override
  String tasksNewListNamed({required String name}) {
    return '新清单：$name';
  }

  @override
  String tasksLocation({required String path}) {
    return '位置：$path';
  }

  @override
  String get tasksCreateAndMove => '创建并移动';

  @override
  String tasksCouldNotReopenTheFile({required String error}) {
    return '无法重新打开文件。$error';
  }

  @override
  String get tasksEditFile => '编辑文件';

  @override
  String get tasksSaveChanges => '保存更改';

  @override
  String get tasksAddList => '添加清单';

  @override
  String get tasksAddFolder => '添加文件夹';

  @override
  String get tasksAddSubfolder => '添加子文件夹';

  @override
  String get commonCreate => '创建';

  @override
  String get tasksRenameList => '重命名清单';

  @override
  String get tasksRenameFolder => '重命名文件夹';

  @override
  String get commonRename => '重命名';

  @override
  String tasksDelete({required String name}) {
    return '删除「$name」？';
  }

  @override
  String tasksThisIsEmpty({required String kind}) {
    return '此$kind为空。';
  }

  @override
  String tasksThisAlsoDeletesTheFoldersAnd({required int n}) {
    return '其中的 $n 项任务和文件夹也将删除。';
  }

  @override
  String tasksDeleteOrKeep({required int n, required String parent}) {
    return '其中有 $n 项任务。移到「$parent」保留，还是一并删除？';
  }

  @override
  String get tasksKeepTasks => '保留任务';

  @override
  String get tasksDeleteAll => '全部删除';

  @override
  String get tasksAll => '所有任务';

  @override
  String get tasksUpcoming => '即将到期';

  @override
  String get tasksCompleted => '已完成';

  @override
  String get tasksYourLists => '我的清单';

  @override
  String get tasksAllLists => '所有清单';

  @override
  String get tasksOpenATextFile => '打开文本文件';

  @override
  String get tasksCreateATextFile => '创建文本文件';

  @override
  String get tasksUndoLastChange => '撤销上次更改';

  @override
  String get tasksStopSelecting => '退出选择';

  @override
  String commonSelected({required int n}) {
    return '已选 $n 项';
  }

  @override
  String get tasksMoveToFolder => '移至文件夹';

  @override
  String get tasksMarkDone => '标为完成';

  @override
  String get tasksDeleteSelected => '删除所选项';

  @override
  String get tasksLists => '清单';

  @override
  String get tasksReloadFile => '重新加载文件';

  @override
  String get tasksToDo => '待办';

  @override
  String get tasksWaiting => '等待中';

  @override
  String get tasksDone => '已完成';

  @override
  String get tasksFindATask => '搜索任务…';

  @override
  String fileNoteCount({required int n}) {
    return '$n 条文件提示';
  }

  @override
  String get tasksFileNotes => '文件提示';

  @override
  String get tasksUnsavedPreview => '预览 · 尚未保存';

  @override
  String get tasksNoTasksInThisView => '暂无任务';

  @override
  String get tasksNoMatchingTasks => '没有匹配的任务。';

  @override
  String get tasksSearchLooksAtTaskTitlesAnd => '可搜索任务标题和分组名称。';

  @override
  String tasksAfter({required String title}) {
    return '完成「$title」后';
  }

  @override
  String tasksReminderDated({required String date}) {
    return '提醒 · $date';
  }

  @override
  String get tasksNotDone => '未完成';

  @override
  String get commonUnselect => '取消选中';

  @override
  String get commonSelect => '选择';

  @override
  String get tasksMarkNotDone => '标为未完成';

  @override
  String tasksAddIn({required String kind, required String name}) {
    return '在「$name」中添加$kind';
  }

  @override
  String tasksOptionsFor({required String name}) {
    return '「$name」的选项';
  }

  @override
  String get tasksDeleteList => '删除清单';

  @override
  String get tasksDeleteFolder => '删除文件夹';

  @override
  String get tasksTheFileChangedOutsideTheApp => '文件已在应用外更改。请重新加载后再操作。';

  @override
  String get commonTomorrow => '明天';

  @override
  String get commonYesterday => '昨天';

  @override
  String tasksTime({required String label}) {
    return '$label时间';
  }

  @override
  String get tasksTheTimeIsSavedWithThe => '只保存提醒时间，不发送通知。';

  @override
  String get commonNone => '无';

  @override
  String tasksClear({required String label}) {
    return '清除$label';
  }

  @override
  String get commonChooseFolder => '选择文件夹';

  @override
  String get tasksNewList => '新清单';

  @override
  String get tasksNewSubfolder => '新子文件夹';

  @override
  String get tasksEnterATitleWithoutSemicolonsOr => '标题不能包含英文分号或换行。';

  @override
  String get tasksCouldNotSavePleaseTryAgain => '保存失败，请重试。';

  @override
  String get tasksAddTask => '添加任务';

  @override
  String get tasksEditTask => '编辑任务';

  @override
  String get tasksDescription => '描述';

  @override
  String get tasksNotesLinksDetails => '备注、链接、详细信息…';

  @override
  String get tasksWhereThisTaskGoes => '任务位置';

  @override
  String get tasksMoveThisTaskToAnotherFolder => '移到其他文件夹';

  @override
  String get tasksDue => '截止日期';

  @override
  String get tasksReminder => '提醒';

  @override
  String get tasksStars => '星级';

  @override
  String tasksStarCount({required int n}) {
    return '$n 星';
  }

  @override
  String get tallyYourTallyFileIsMissing => '找不到 Tally 文件。';

  @override
  String get tallyEnterANumberSuchAs2 => '请输入数字，例如 2 或 0.5。';

  @override
  String get tallyInvalidAmount => '数值无效';

  @override
  String get tallyInvalidCounter => '计数器无效';

  @override
  String get tallyUpdateCalicoToOpenThisTally =>
      '请更新 calico 后再打开此 Tally 文件。原文件已保留。';

  @override
  String get tallyCannotReadTheTallyFileIt => '无法读取 Tally 文件。原文件已保留。';

  @override
  String get tallyAddCounter => '添加计数器';

  @override
  String get tallyNoCountersYet => '暂无计数器';

  @override
  String tallyToday({required String amount}) {
    return '今天 $amount';
  }

  @override
  String tallySubtract({required String amount}) {
    return '减去 $amount';
  }

  @override
  String tallyAdd({required String amount}) {
    return '加上 $amount';
  }

  @override
  String get tallyEnterAnAmount => '请输入数值。';

  @override
  String get tallyDeleteCounter => '删除计数器？';

  @override
  String tallyAndItsEntireHistoryWillBe({required String name}) {
    return '将删除「$name」及其全部历史记录。';
  }

  @override
  String get tallyThisCounterWasDeleted => '这个计数器已删除';

  @override
  String get tallyAllTime => '累计';

  @override
  String get tallyTakeAway => '减去';

  @override
  String get tallyThisWeek => '本周';

  @override
  String get tallyThisMonth => '本月';

  @override
  String get tallyDeletedAChange => '已删除一条记录';

  @override
  String get tallyEnterAName => '请输入名称。';

  @override
  String get tallyTheStepMustBeMoreThan => '每次增减的数值必须大于零。';

  @override
  String get tallyEditCounter => '编辑计数器';

  @override
  String get tallyStepSize => '每次增减量';

  @override
  String get tallyUnitOptional => '单位（选填）';

  @override
  String get tallyEditChange => '编辑记录';

  @override
  String get tallyAmount => '数值';

  @override
  String get tallyEnterAnAmountOrDeleteThe => '请输入数值或删除这条记录。';

  @override
  String get sharedInvalidDate => '日期无效';

  @override
  String get sharedInvalidTimestamp => '时间戳无效';

  @override
  String sharedH({required String hours}) {
    return '$hours 小时';
  }

  @override
  String sharedMin({required String minutes}) {
    return '$minutes 分钟';
  }

  @override
  String sharedS({required String s}) {
    return '饱和度 $s%';
  }

  @override
  String sharedL({required String l}) {
    return '亮度 $l%';
  }

  @override
  String get sharedSaturationAndLightness => '饱和度和亮度';

  @override
  String colourDescription({required String l, required String s}) {
    return '饱和度 $s%，亮度 $l%';
  }

  @override
  String get sharedHue => '色相';

  @override
  String sharedDegrees({required String h}) {
    return '$h 度';
  }

  @override
  String get kronoTapBlocksToSelect => '点选时间格';

  @override
  String kronoBlockSelection({required int n}) {
    return '已选 $n 格 · 请选择标签';
  }

  @override
  String get kronoAlsoSelectEveryBlockBetweenThe => '选中首尾之间的所有时间格';

  @override
  String get kronoRange => '连选';

  @override
  String get kronoSelectTheWholeDay => '选中全天';

  @override
  String get kronoAll => '全部';

  @override
  String get kronoCancelSelection => '取消选择';

  @override
  String get kronoEraser => '橡皮擦';

  @override
  String get travelTransit => '行程';

  @override
  String get travelTapWhenYouLeave => '点选出发时间';

  @override
  String get travelSetUp => '设置';

  @override
  String get travelFlight => '航班';

  @override
  String get travelTrain => '火车';

  @override
  String get travelBus => '巴士';

  @override
  String get travelBoat => '船';

  @override
  String get travelCar => '汽车';

  @override
  String get travelOther => '其他';

  @override
  String get travelFrom => '出发地';

  @override
  String get travelTo => '目的地';

  @override
  String get travelWhereTo => '去哪里？';

  @override
  String get travelWhereFrom => '从哪里出发？';

  @override
  String get travelCity => '城市';

  @override
  String get travelSameTime => '无时差';

  @override
  String get travelDifference => '时差';

  @override
  String get travelFlightTime => '飞行时间';

  @override
  String get travelTime => '路程时间';

  @override
  String get travelNotSet => '未设置';

  @override
  String get travelLeaves => '出发';

  @override
  String get travelTimeZone => '时区';

  @override
  String get travelLands => '降落';

  @override
  String get travelArrives => '到达';

  @override
  String get travelLess => '减少';

  @override
  String get travelMore => '增加';

  @override
  String get travelEarlier => '提前';

  @override
  String get travelLater => '推迟';

  @override
  String get travelRemove => '移除';

  @override
  String get travelDone => '完成';

  @override
  String travelHoursMinutes({required String hours, required int minutes}) {
    return '$hours $minutes 分钟';
  }

  @override
  String travelRoute({required String from, required String to}) {
    return '$from至$to';
  }

  @override
  String travelInZone({required String place, required String zone}) {
    return '$place，$zone';
  }

  @override
  String travelDates({required String from, required String to}) {
    return '$from至$to';
  }

  @override
  String travelAfterLeaving({required String time, required String tag}) {
    return '出发后 $time，$tag';
  }

  @override
  String travelUse({required String name}) {
    return '使用“$name”';
  }

  @override
  String get travelClash => '与另一段行程重叠。';

  @override
  String get kronoInvalidEventHeader => '事件头无效';

  @override
  String get kronoInvalidSlot => '时间格无效';

  @override
  String get kronoUnknownChange => '无法识别的更改';

  @override
  String get kronoEmptyEvent => '空事件';

  @override
  String kronoCannotReadTheOriginalIsUnchanged({required String name}) {
    return '无法读取 $name。原文件已保留。';
  }

  @override
  String get kronoEveryday => '日常';

  @override
  String get kronoSleep => '睡眠';

  @override
  String get kronoWork => '工作';

  @override
  String get kronoFood => '饮食';

  @override
  String get presetMove => '活动';

  @override
  String get kronoLife => '生活';

  @override
  String get kronoRest => '休息';

  @override
  String get kronoFocus => '专注';

  @override
  String get kronoDeepWork => '深度工作';

  @override
  String get kronoLearning => '学习';

  @override
  String get kronoCreating => '创作';

  @override
  String get kronoAdmin => '杂务';

  @override
  String get kronoBreak => '短休';

  @override
  String get fileThisFileChangedOutsideTheApp => '文件已在应用外更改。请重新加载后再保存。';

  @override
  String get fileFileError => '文件出错。';

  @override
  String fileTheSystemRefusedTheRequest({required String code}) {
    return '系统拒绝了请求（$code）。';
  }

  @override
  String get fileTheFileIsNotInA => '无法识别文件格式。';

  @override
  String get fileInvalidRelativeDataPath => '数据文件的相对路径无效';

  @override
  String get fileDataFolderIsUnavailable => '数据文件夹不可用';

  @override
  String get fileRefusingToRemoveALink => '无法移除链接';

  @override
  String get fileThatPictureIsLargerThan20 => '图片超过了 20 MB。';

  @override
  String get fileChooseAJPEGPNGWebPGIF => '请选择 JPEG、PNG、WebP、GIF 或 BMP 图片。';

  @override
  String get reminderTitle => 'Kronoblok 记录提醒';

  @override
  String reminderBody({required String time}) {
    return '请补记 $time 以来的活动。';
  }

  @override
  String reminderMinutes({required int n}) {
    return '$n 分钟';
  }

  @override
  String get reminder1Hour => '1 小时';

  @override
  String reminderHours({required String hours}) {
    return '$hours 小时';
  }

  @override
  String reminderNextDate({required String date, required String time}) {
    return '下次提醒约在$date $time';
  }

  @override
  String get reminderReminders => '提醒';

  @override
  String get reminderANudgeToFillInWhat => '定时提醒我记录日程';

  @override
  String reminderEvery({required String interval}) {
    return '每 $interval 一次';
  }

  @override
  String reminderH({required int n}) {
    return '$n 小时';
  }

  @override
  String get reminder30Minutes => '30 分钟';

  @override
  String get reminder24Hours => '24 小时';

  @override
  String get reminderNotificationsAreOffForCalicoReminders =>
      'calico 的通知已关闭，无法显示提醒。';

  @override
  String get reminderOpenNotificationSettings => '打开通知设置';

  @override
  String get reminderOnThisComputerRemindersWorkWhile =>
      'calico 打开或最小化时才能收到提醒。';

  @override
  String get fileCannotReadTheKronoblokDatabaseThe =>
      '无法读取 Kronoblok 数据。原文件已保留。';

  @override
  String get fileUnsupportedKronoblokFormatTheFilesHave =>
      '不支持此 Kronoblok 格式。原文件均已保留。';

  @override
  String fileCannotReadKronoblokDataForThe({required String month}) {
    return '无法读取 Kronoblok 的 $month 数据。原文件已保留。';
  }

  @override
  String get fileTheMonthlyDataPathIsNot => '月度数据路径指向的不是文件夹。';

  @override
  String get fileMonthlyHistoryExistsButItsSettings =>
      '找到了月度记录，但缺少设置文件。请先恢复设置文件。';

  @override
  String get fileAMonthlyHistoryFileIsMissing => '缺少一份月度记录文件。请先恢复该文件再继续。';

  @override
  String get fileYourDataFileIsMissingChoose => '找不到数据文件。请重新选择所在文件夹。';

  @override
  String get fileYourDataFileIsMissing => '找不到数据文件。';

  @override
  String get fileOpenADataFileFirst => '请先打开数据文件。';

  @override
  String get fileAnActivityEditMustStayWithin => '一次编辑只能涉及同一个月的活动。';

  @override
  String get homeTheme => '主题';

  @override
  String get homeOnePaletteForAllSixTools => '主题适用于所有工具。';

  @override
  String homeWhichFileShouldOpen({required String app}) {
    return '用 $app 打开哪个文件？';
  }

  @override
  String get homeSeveralFilesWereFoundYourChoice => '找到多个文件。下次将自动打开所选文件。';

  @override
  String get homeKronoblok => '日程记录（每半小时一格）';

  @override
  String get homePlainTasks => '待办列表';

  @override
  String get homeMochaList => '阅读与观影记录';

  @override
  String get homeDaymark => '倒数日';

  @override
  String get homeTally => '计数器';

  @override
  String get homeMeigen => '发表名言！';

  @override
  String get homeNotChosenYet => '尚未选择';

  @override
  String get homeYourFilesStayInYourFolder => '数据以纯文本和 JSON 格式保存。';

  @override
  String get homeHome => '首页';

  @override
  String get homeMenu => '菜单';

  @override
  String get homeChooseWhereYourDataLives => '选择数据文件夹';

  @override
  String get storageIntro => '各工具分别保存文件。可以选择已有的同步文件夹。';

  @override
  String get homeChooseDataFolder => '选择数据文件夹';

  @override
  String get homeDismiss => '关闭';

  @override
  String get homeChangeFolder => '更换文件夹';

  @override
  String get homeReloadFolder => '重新加载文件夹';

  @override
  String get homeNoFolderChosen => '尚未选择文件夹';

  @override
  String get homeChooseTheFolderWithYourData => '选择数据所在的文件夹，或选择空文件夹。';

  @override
  String get homeThisFolderIsEmpty => '这个文件夹是空的';

  @override
  String get storageFirstUse => '首次打开工具时会自动创建文件。';

  @override
  String get themeLavenderHaze => '薰衣草薄雾';

  @override
  String get themePaleLilacAndDeepVioletDreamy => '浅紫、深紫';

  @override
  String get themeDesertRose => '沙漠玫瑰';

  @override
  String get themeDustyRoseAndBurgundySoftAnd => '灰粉、酒红';

  @override
  String get themeOceanDepths => '深海';

  @override
  String get themeCalmNavyAndTealSeriousFocused => '藏蓝、青绿';

  @override
  String get themeSunsetBoulevard => '日落大道';

  @override
  String get themeWarmOrangeAndSandEnergetic => '橙色、沙色';

  @override
  String get themeForestCanopy => '林冠';

  @override
  String get themeDeepGreensOnIvoryQuietEarthy => '深绿、象牙白';

  @override
  String get themeModernMinimalist => '极简灰';

  @override
  String get themeGreysOnlyVeryCleanLittlePersonality => '灰阶';

  @override
  String get themeGoldenHour => '金色时刻';

  @override
  String get themeMustardAndChocolateCosyAutumnal => '芥末黄、深棕';

  @override
  String get themeArcticFrost => '极地霜色';

  @override
  String get themeIcyBlueAndSteelCrispClinical => '冰蓝、钢灰';

  @override
  String get themeBotanicalGarden => '植物园';

  @override
  String get themeFernMarigoldTerracottaLively => '蕨绿、橙黄、陶土红';

  @override
  String get themeTechInnovation => '电光蓝';

  @override
  String get themeDarkWithElectricBlueBoldTechy => '深色背景、亮蓝';

  @override
  String get themeMidnightGalaxy => '午夜星河';

  @override
  String get themeDeepPurpleDarkModeDramatic => '深紫色夜间主题';

  @override
  String get themePebblePaper => '卵石与纸';

  @override
  String get themeCreamInkAndAWarmClay => '米白、墨黑、陶土色';

  @override
  String get themeMidnightMocha => '午夜摩卡';

  @override
  String get themeDesertRoseAfterDarkForNight => '沙漠玫瑰的深色版';

  @override
  String get themeSageNotebook => '鼠尾草手账';

  @override
  String get themeSoftGreensLikeAPaperPlanner => '浅灰绿';

  @override
  String get themePaperInk => '纸与墨';

  @override
  String get themeBlackAndWhiteWithOneRed => '黑、白、红';

  @override
  String get themeCitrusGrove => '柑橘园';

  @override
  String get themeSunnyCreamAndOrangeCheerful => '奶油白、橘色';

  @override
  String get themeNordicFjord => '北欧峡湾';

  @override
  String get themeMistyBlueGreyAndSlateCool => '蓝灰、岩灰';

  @override
  String get sharedClearSearch => '清除搜索';

  @override
  String get sharedRetry => '重试';

  @override
  String get sharedBack => '返回';

  @override
  String get sharedLegacyFilesConflictAllOriginalsAre => '旧版文件有冲突。原文件均已保留。';

  @override
  String get sharedYourTasksFileIsMissing => '找不到任务文件。';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageNote => '只更改界面语言。';

  @override
  String get listNoun => '清单';

  @override
  String get folderNoun => '文件夹';

  @override
  String get subfolderNoun => '子文件夹';

  @override
  String get taskOverdue => '已逾期';

  @override
  String taskOverdueDate({required String date}) {
    return '已逾期 · $date';
  }

  @override
  String taskDueDate({required String date}) {
    return '截止 · $date';
  }

  @override
  String get taskUnknownParent => '未找到前置任务';

  @override
  String get taskAfterUnknown => '等待前置任务，引用尚未解析';

  @override
  String get slotEmpty => '未记录';

  @override
  String slotDescription({
    required String end,
    required String start,
    required String tag,
  }) {
    return '$start 至 $end，$tag';
  }

  @override
  String get reminderChannel => 'Kronoblok 提醒';

  @override
  String get reminderChannelBody => '定时提醒你记录日程。';

  @override
  String reminderToday({required String time}) {
    return '下次提醒约在今天 $time';
  }

  @override
  String reminderTomorrow({required String time}) {
    return '下次提醒约在明天 $time';
  }

  @override
  String nextLineToday({required String time}) {
    return '下次可发表时间：$time';
  }

  @override
  String nextLineTomorrow({required String time}) {
    return '下次可发表时间：明天 $time';
  }

  @override
  String get daymarkWidgetList => 'Daymark 列表';

  @override
  String get daymarkDate => '日期';

  @override
  String get daymarkLast => '上一次';

  @override
  String get tallyAddButton => '加上';

  @override
  String get moveAction => '移动';

  @override
  String tallyMeasure({required String amount, required String unit}) {
    return '$amount $unit';
  }

  @override
  String get daymarkTodayOne => '今天 · 第 1 天';

  @override
  String daymarkTime({required String date, required String time}) {
    return '$date $time';
  }

  @override
  String durationMixed({required String days, required String hours}) {
    return '$days 天 $hours 小时';
  }

  @override
  String durationHoursMinutes({
    required String hours,
    required String minutes,
  }) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String get noRating => '暂无评分';

  @override
  String get expand => '展开';

  @override
  String get collapse => '收起';

  @override
  String get fold => '折叠';

  @override
  String get untracked => '未记录';

  @override
  String restoredTitle({required String title}) {
    return '已恢复「$title」';
  }

  @override
  String archivedTitle({required String title}) {
    return '已归档「$title」';
  }

  @override
  String get archivePage => '归档记录';

  @override
  String moveTreeExpand({required String name}) {
    return '展开「$name」';
  }

  @override
  String moveTreeCollapse({required String name}) {
    return '收起「$name」';
  }

  @override
  String folderAdd({required String name}) {
    return '在「$name」中添加文件夹';
  }

  @override
  String subfolderAdd({required String name}) {
    return '在「$name」中添加子文件夹';
  }

  @override
  String get taskListEmpty => '这个清单是空的。';

  @override
  String get taskFolderEmpty => '这个文件夹是空的。';

  @override
  String get tasksHeading => '任务';

  @override
  String get widgetAddTaskButton => '添加任务';

  @override
  String get reminderOff => '关闭提醒';

  @override
  String timeLeft({required String duration}) {
    return '还需等待 $duration';
  }

  @override
  String get languageEnglish => 'English (UK)';

  @override
  String get languageChinese => '简体中文';

  @override
  String get languageJapanese => '日本語';

  @override
  String get widgetDescription =>
      '在「我的一天」或 Plain Tasks 文件夹里勾选、添加任务，或查看 MochaList。';

  @override
  String get daymarkWidgetDescription => '显示指定日期与今天相差的天数。';

  @override
  String get daymarkListWidgetDescription => '按选定顺序显示多条记录。';

  @override
  String get meigenWidgetDescription => '随机显示一条名言。';

  @override
  String get widgetOpenCalico => '打开 calico';

  @override
  String get widgetChooseFolder => '选择清单或文件夹';

  @override
  String get widgetSetup => '请在 calico 中选择数据文件夹。';

  @override
  String get widgetDaysLeft => '天后';

  @override
  String get widgetDayLeft => '天后';

  @override
  String get widgetDaysAgo => '天前';

  @override
  String get widgetDayAgo => '天前';

  @override
  String widgetPickPosition({required int n}) {
    return '第 $n 项';
  }

  @override
  String get calendarMonShort => '周一';

  @override
  String get calendarMonFull => '星期一';

  @override
  String get calendarTueShort => '周二';

  @override
  String get calendarTueFull => '星期二';

  @override
  String get calendarWedShort => '周三';

  @override
  String get calendarWedFull => '星期三';

  @override
  String get calendarThuShort => '周四';

  @override
  String get calendarThuFull => '星期四';

  @override
  String get calendarFriShort => '周五';

  @override
  String get calendarFriFull => '星期五';

  @override
  String get calendarSatShort => '周六';

  @override
  String get calendarSatFull => '星期六';

  @override
  String get calendarSunShort => '周日';

  @override
  String get calendarSunFull => '星期日';

  @override
  String get calendarMonth1 => '1月';

  @override
  String get calendarMonth2 => '2月';

  @override
  String get calendarMonth3 => '3月';

  @override
  String get calendarMonth4 => '4月';

  @override
  String get calendarMonth5 => '5月';

  @override
  String get calendarMonth6 => '6月';

  @override
  String get calendarMonth7 => '7月';

  @override
  String get calendarMonth8 => '8月';

  @override
  String get calendarMonth9 => '9月';

  @override
  String get calendarMonth10 => '10月';

  @override
  String get calendarMonth11 => '11月';

  @override
  String get calendarMonth12 => '12月';

  @override
  String get daymarkReset => '重置';

  @override
  String get daymarkResettable => '允许重置';

  @override
  String daymarkResetDone({required String title}) {
    return '已重置「$title」';
  }

  @override
  String get daymarkMoreOften => '缩短间隔';

  @override
  String get daymarkLessOften => '延长间隔';

  @override
  String get daymarkShowAs => '显示方式';

  @override
  String get daymarkStyleNumber => '数字';

  @override
  String get daymarkStyleBar => '进度条';

  @override
  String get daymarkStyleBlocks => '方格';

  @override
  String get daymarkDaily => '每天';

  @override
  String get daymarkWeekly => '每周';

  @override
  String get daymarkUnitSeconds => '秒';

  @override
  String get daymarkUnitMinutes => '分钟';

  @override
  String get daymarkUnitHours => '小时';

  @override
  String get daymarkUnitDays => '天';

  @override
  String get daymarkUnitWeeks => '周';

  @override
  String get daymarkUnitYears => '年';

  @override
  String daymarkEveryDays({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '每 $n 天',
      one: '每天',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryWeeks({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '每 $n 周',
      one: '每周',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryMonths({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '每 $n 个月',
      one: '每月',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryYears({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '每 $n 年',
      one: '每年',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryWeekday({required String days}) {
    return '每逢$days';
  }

  @override
  String daymarkEveryWeeksOn({required int n, required String days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '每 $n 周',
      one: '每周',
    );
    return '$_temp0（$days）';
  }

  @override
  String daymarkWeekdayList({required String days, required String last}) {
    return '$days和$last';
  }

  @override
  String get emojiChoose => '选择表情符号';

  @override
  String get emojiSearch => '搜索';

  @override
  String get emojiNoneFound => '未找到表情符号';

  @override
  String get emojiNone => '无表情符号';

  @override
  String get emojiSmileys => '笑脸';

  @override
  String get emojiPeople => '人物';

  @override
  String get emojiNature => '动物与自然';

  @override
  String get emojiFood => '食物与饮料';

  @override
  String get emojiPlaces => '地点与天气';

  @override
  String get emojiActivities => '活动';

  @override
  String get emojiObjects => '物品';

  @override
  String get emojiSymbols => '符号';

  @override
  String get meigenLook => '表情、颜色和图案';

  @override
  String get meigenPattern => '图案';

  @override
  String get meigenNoPattern => '无图案';

  @override
  String get patternDots => '波点';

  @override
  String get patternStripes => '条纹';

  @override
  String get patternGrid => '网格';

  @override
  String get patternWaves => '波浪';

  @override
  String get patternConfetti => '彩纸屑';

  @override
  String daymarkSecondsUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '秒后');
    return '$_temp0';
  }

  @override
  String daymarkSecondsSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '秒前');
    return '$_temp0';
  }

  @override
  String daymarkMinutesUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '分钟后');
    return '$_temp0';
  }

  @override
  String daymarkMinutesSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '分钟前');
    return '$_temp0';
  }

  @override
  String daymarkHoursUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '小时后');
    return '$_temp0';
  }

  @override
  String daymarkHoursSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '小时前');
    return '$_temp0';
  }

  @override
  String daymarkWeeksUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '周后');
    return '$_temp0';
  }

  @override
  String daymarkWeeksSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '周前');
    return '$_temp0';
  }

  @override
  String daymarkWeeksDaysUntil({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '周 $days 天后',
    );
    return '$_temp0';
  }

  @override
  String daymarkWeeksDaysSince({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '周 $days 天前',
    );
    return '$_temp0';
  }

  @override
  String daymarkYearsUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '年后');
    return '$_temp0';
  }

  @override
  String daymarkYearsSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '年前');
    return '$_temp0';
  }

  @override
  String daymarkYearsDaysUntil({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '年 $days 天后',
    );
    return '$_temp0';
  }

  @override
  String daymarkYearsDaysSince({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '年 $days 天前',
    );
    return '$_temp0';
  }
}
