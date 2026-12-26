// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get widgetNoDaymarksYet => '記録はありません';

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get widgetOpenDaymark => 'Daymark を開く';

  @override
  String get widgetChooseDaymarks => '記録を選択';

  @override
  String get widgetChooseADaymark => '記録を選択';

  @override
  String get commonSave => '保存';

  @override
  String widgetSelectedPosition({required int n}) {
    return '選択済み、$n番目';
  }

  @override
  String get widgetCannotReadTheFileOpenCalico =>
      'ファイルを読み込めません。calico でご確認ください。';

  @override
  String get widgetChooseAnotherDaymark => '別の記録を選択';

  @override
  String get widgetChooseOtherDaymarks => '記録を選び直す';

  @override
  String get widgetFolderPickerAlreadyOpen => 'フォルダの選択画面はすでに開いています';

  @override
  String get widgetPicturePickerAlreadyOpen => '画像の選択画面はすでに開いています';

  @override
  String get widgetInternalStorage => '内部ストレージ/';

  @override
  String get widgetFolderIsNotEmpty => 'フォルダにファイルが残っています';

  @override
  String widgetCouldNotRemove({required String name}) {
    return '「$name」を削除できません';
  }

  @override
  String get widgetDataFolderUnavailable => 'データフォルダを開けません';

  @override
  String get widgetThatPictureCouldNotBeRead => 'この画像を読み込めません。';

  @override
  String get widgetThatPictureIsTooLarge => '画像が大きすぎます。';

  @override
  String get widgetNoQuotesYetTheFirstLine => '名言はありません';

  @override
  String get tasksMyDay => '今日の予定';

  @override
  String get widgetOpenMochaListInCalicoOnceTo => '先に MochaList を一度開いてください。';

  @override
  String get widgetMochaListFileNotFound => 'MochaList のファイルが見つかりません。';

  @override
  String get widgetOpenPlainTasksInCalicoOnce => '先に Plain Tasks を一度開いてください。';

  @override
  String get widgetTasksFileNotFound => 'タスクのファイルが見つかりません。';

  @override
  String widgetOutOf5Stars({required String rating}) {
    return '5つ星のうち$ratingつ星';
  }

  @override
  String get widgetMyList => 'マイリスト';

  @override
  String get widgetUntitled => '無題';

  @override
  String widgetNothingInYetTapToAdd({required String name}) {
    return '「$name」にタスクはありません。＋で追加できます。';
  }

  @override
  String get widgetNoTasksYet => 'タスクはありません';

  @override
  String get widgetAllDone => 'すべて完了 ✓';

  @override
  String get widgetYourListIsEmpty => 'リストは空です';

  @override
  String get mediaInProgress => '進行中';

  @override
  String get mediaWishList => '気になる';

  @override
  String get widgetNothingInProgressOrOnThe => '進行中・気になる作品はありません';

  @override
  String get widgetAddATask => 'タスクを追加';

  @override
  String get widgetTasksFirstOpen => '先に calico で Plain Tasks を一度開いてください。';

  @override
  String get widgetTheTasksFileCouldNotBe =>
      'タスクのファイルを読み込めません。calico でご確認ください。';

  @override
  String get widgetNewTask => '新しいタスク';

  @override
  String widgetAddTo({required String folder}) {
    return '「$folder」に追加';
  }

  @override
  String get widgetWhatNeedsDoing => 'タスク名';

  @override
  String get widgetCouldNotAddTheTaskOpen =>
      'タスクを追加できません。calico でファイルをご確認ください。';

  @override
  String get commonAdd => '追加';

  @override
  String get widgetShowOnTheWidget => 'ウィジェットに表示';

  @override
  String get widgetAListOrAFolderInside => 'リストまたはリスト内のフォルダ';

  @override
  String get widgetThisFileHasNoListsYet => 'このファイルにリストはありません。';

  @override
  String get commonClose => '閉じる';

  @override
  String get commonClear => 'クリア';

  @override
  String get kronoDataFileUnavailable => 'データファイルを開けません';

  @override
  String get commonUndo => '元に戻す';

  @override
  String get commonDataFolder => 'データフォルダ';

  @override
  String get kronoKronoblokSettings => 'Kronoblok の設定';

  @override
  String get kronoDay => '日';

  @override
  String get kronoWeek => '週';

  @override
  String get commonTags => 'タグ';

  @override
  String get commonToday => '今日';

  @override
  String get kronoPreviousDay => '前日';

  @override
  String get kronoPreviousWeek => '前の週';

  @override
  String get kronoNextDay => '翌日';

  @override
  String get kronoNextWeek => '次の週';

  @override
  String get kronoTrackedThisWeek => '今週の記録時間';

  @override
  String get kronoWhereTheTimeWent => '時間の内訳';

  @override
  String get kronoUnknownTag => '不明なタグ';

  @override
  String get kronoYourPalette => 'パレット';

  @override
  String get commonNewTag => '新しいタグ';

  @override
  String get kronoStarterSets => 'タグのセット';

  @override
  String get kronoAddAReadyMadeGroupOf => 'タグのセットをパレットに追加します。';

  @override
  String kronoAddedTheTags({required String name}) {
    return '「$name」のタグを追加しました';
  }

  @override
  String kronoArchived({required int n}) {
    return 'アーカイブ済み（$n）';
  }

  @override
  String get commonRestoreTag => 'タグを戻す';

  @override
  String get commonEnterAName => '名前を入力してください';

  @override
  String get kronoEnterASixDigitHexColour => '16進数6桁で色を指定してください';

  @override
  String get commonEditTag => 'タグを編集';

  @override
  String get commonName => '名前';

  @override
  String get kronoHexColour => 'カラーコード';

  @override
  String get kronoPresets => 'プリセット';

  @override
  String colourValue({required String hex}) {
    return '色 $hex';
  }

  @override
  String get commonArchive => 'アーカイブ';

  @override
  String get commonDataFile => 'データファイル';

  @override
  String get commonReload => '再読み込み';

  @override
  String daymarkDaysSince({required String date, required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$dateから$nString日';
  }

  @override
  String get daymarkNoRecordYet => 'まだ記録なし';

  @override
  String get daymarkRecordNow => '今を記録';

  @override
  String get daymarkYourDaymarkFileIsMissing => 'Daymark のファイルが見つかりません。';

  @override
  String get daymarkThatTimeIsStillToCome => '未来の時刻は指定できません。';

  @override
  String get commonEnterATitle => 'タイトルを入力してください。';

  @override
  String get daymarkAddDaymark => '記録を追加';

  @override
  String get daymarkEditDaymark => '記録を編集';

  @override
  String get daymarkCountDays => '日数の数え方';

  @override
  String get daymarkToOrFromADate => '日付を指定';

  @override
  String get daymarkSinceILastDidIt => '前回からの日数';

  @override
  String get commonTitle => 'タイトル';

  @override
  String get daymarkRepeat => '繰り返し';

  @override
  String get daymarkWhenTheDayIsOver => '当日が過ぎたら';

  @override
  String get daymarkCountTheFirstDay => '初日を含める';

  @override
  String get daymarkEmoji => '絵文字';

  @override
  String get daymarkPicture => '画像';

  @override
  String get daymarkRemovePicture => '画像を外す';

  @override
  String get commonColour => '色';

  @override
  String get daymarkNoColour => '色なし';

  @override
  String get commonMixAColour => '色を作る';

  @override
  String get daymarkNeverRepeat => '繰り返さない';

  @override
  String get daymarkMonthly => '毎月';

  @override
  String get daymarkYearly => '毎年';

  @override
  String get daymarkKeepCounting => '経過日数を表示';

  @override
  String get daymarkDay1 => '1日目';

  @override
  String daymarkIncludingToday({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '今日を含めて$nString日';
  }

  @override
  String daymarkDaysLeft({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return 'あと$nString日';
  }

  @override
  String daymarkOrdinal({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString日目';
  }

  @override
  String daymarkDaysAgo({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString日前';
  }

  @override
  String get daymarkInvalidEntry => '無効な記録です';

  @override
  String get daymarkUpdateCalicoToOpenThisDaymark =>
      'このバージョンでは Daymark のファイルを開けません。アプリを更新してください。元のファイルは残っています。';

  @override
  String get daymarkDuplicateIdentifiers => 'ID が重複しています';

  @override
  String get daymarkUnsupported => '未対応です';

  @override
  String get daymarkCannotReadTheDaymarkFileIt =>
      'Daymark のファイルを読み込めません。元のファイルは残っています。';

  @override
  String get daymarkHowManyDaysUntilThenHow => '日付を指定するか、前回の日時を記録します。';

  @override
  String get daymarkComingUp => 'これから';

  @override
  String get daymarkLookingBack => '過去';

  @override
  String daymarkRecorded({required String title}) {
    return '「$title」を記録しました';
  }

  @override
  String get daymarkNothingArchived => 'アーカイブは空です';

  @override
  String get commonRestore => '元に戻す';

  @override
  String get daymarkDeleteDaymark => 'この記録を削除しますか？';

  @override
  String daymarkWillBeDeleted({required String title}) {
    return '「$title」を削除します。';
  }

  @override
  String daymarkDeleteHistory({required int n, required String title}) {
    return '「$title」と履歴$n件をすべて削除します。';
  }

  @override
  String daymarkDeleted({required String title}) {
    return '「$title」を削除しました';
  }

  @override
  String get daymarkThisDaymarkWasDeleted => 'この記録は削除されました';

  @override
  String get commonEdit => '編集';

  @override
  String get commonDelete => '削除';

  @override
  String daymarkTodayIsDay({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '今日で$nString日目';
  }

  @override
  String daymarkDaysToday({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '今日で$nString日';
  }

  @override
  String get daymarkNextMilestone => '次の節目';

  @override
  String daymarkDay({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString日目';
  }

  @override
  String daymarkDayCount({required int n}) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString日';
  }

  @override
  String get daymarkRepeats => '繰り返し';

  @override
  String daymarkFrom({required String date}) {
    return '$dateから';
  }

  @override
  String get daymarkAverageInterval => '平均間隔';

  @override
  String get daymarkLongestInterval => '最長間隔';

  @override
  String get commonHistory => '履歴';

  @override
  String get daymarkDeletedARecord => '履歴を1件削除しました';

  @override
  String get daymarkEditRecord => '記録を編集';

  @override
  String get mediaYourMochaListDatabaseIsMissing =>
      'MochaList のデータファイルが見つかりません。';

  @override
  String get mediaOpenAMochaListDatabaseFirst =>
      '先に MochaList のデータファイルを開いてください。';

  @override
  String get mediaFinished => '完了';

  @override
  String get mediaOnHold => '保留中';

  @override
  String get mediaDropped => '途中でやめた';

  @override
  String get mediaInvalidTag => '無効なタグです';

  @override
  String get mediaBook => '本';

  @override
  String get mediaPlay => '演劇';

  @override
  String get mediaStageShow => 'ステージ';

  @override
  String get mediaMusical => 'ミュージカル';

  @override
  String get mediaFilm => '映画';

  @override
  String get mediaAnime => 'アニメ';

  @override
  String get mediaTVDrama => 'ドラマ';

  @override
  String get mediaOther => 'その他';

  @override
  String get mediaUpdateCalicoToOpenThisMochaList =>
      'この MochaList のデータを開くには calico を更新してください。元のファイルは残っています。';

  @override
  String get mediaInvalidOrDuplicateIdentifiers => 'ID が無効か重複しています';

  @override
  String get mediaCannotReadMochaListDataTheFile =>
      'MochaList のデータを読み込めません。元のファイルは残っています。';

  @override
  String get mediaDeleteEntry => 'この作品を削除しますか？';

  @override
  String mediaWillBeRemovedFromYourList({required String title}) {
    return 'リストから「$title」を削除します。';
  }

  @override
  String mediaMovedTo({required String status}) {
    return '「$status」に移動しました';
  }

  @override
  String get commonMore => 'その他';

  @override
  String get mediaAddEntry => '作品を追加';

  @override
  String get mediaFindAnEntry => '作品を検索…';

  @override
  String get mediaGroupEntries => '作品のグループ分け';

  @override
  String get mediaGroupByStatus => '状態別';

  @override
  String get mediaGroupByTag => 'タグ別';

  @override
  String get mediaEverything => 'すべて';

  @override
  String get mediaNothingMatches => '該当する作品はありません';

  @override
  String get mediaSearchHelp => '検索語を変えるか、タグの絞り込みを解除してください。';

  @override
  String get mediaYourListIsEmpty => '作品はありません';

  @override
  String get mediaAddSomethingYouDLikeTo => '作品を追加すると、進み具合や評価を記録できます。';

  @override
  String get mediaUntagged => 'タグなし';

  @override
  String get mediaEntryActions => '作品の操作';

  @override
  String get mediaMoveTo => '移動先';

  @override
  String get mediaRating => '評価';

  @override
  String get mediaUnrated => '未評価';

  @override
  String mediaOutOf5({required String rating}) {
    return '5点満点中$rating点';
  }

  @override
  String get mediaEnterATitleAndChooseA => 'タイトルを入力し、タグを選んでください。';

  @override
  String get mediaEditEntry => '作品を編集';

  @override
  String get commonTag => 'タグ';

  @override
  String get commonStatus => '状態';

  @override
  String get mediaRatingTapOrSlide => '評価・タップまたはスライド';

  @override
  String mediaRating5({required String rating}) {
    return '評価・$rating / 5';
  }

  @override
  String get mediaClearRating => '評価を取り消す';

  @override
  String get commonNotes => 'メモ';

  @override
  String get commonAddTag => 'タグを追加';

  @override
  String get mediaTapATagToRenameIt => 'タップで名前を変更できます。アーカイブしたタグは既存の作品にのみ残ります。';

  @override
  String get commonArchived => 'アーカイブ済み';

  @override
  String get commonArchiveTag => 'タグをアーカイブ';

  @override
  String get commonATagWithThisNameAlready => '同じ名前のタグがあります';

  @override
  String get meigenYourMeigenFileIsMissing => 'Meigen のファイルが見つかりません。';

  @override
  String get meigenALineWasSavedLessThan => '前回の投稿から1時間たっていません。入力内容は残っています。';

  @override
  String meigenCopySkipped({required String name}) {
    return '同期の競合コピーを読み取れないため、その内容は表示されていません。ファイルはフォルダーに残っています：$name';
  }

  @override
  String get meigenThisLineWasDeleted => 'この一言は削除されました。';

  @override
  String get meigenWriteSomethingFirst => '内容を入力してください。';

  @override
  String get meigenKeepItToOneLine => '入力は1行までです。';

  @override
  String meigenYourLineWasnTSaved({required String error}) {
    return '$error この一言は保存されていません。';
  }

  @override
  String get meigenPublish => '名言を残す';

  @override
  String get meigenReopenMeigenToWriteYourNext =>
      '次の一言を書くには Meigen を開き直してください。';

  @override
  String meigenNextDated({required String date, required String time}) {
    return '次回の投稿：$date $time以降';
  }

  @override
  String get meigenKeepItToOneLineThe => '複数行のテキストは貼り付けられません。';

  @override
  String get meigenOneLine => 'ひとこと入力';

  @override
  String get meigenDeleteLine => 'この一言を削除しますか？';

  @override
  String get commonThisCannotBeUndone => 'この操作は取り消せません。';

  @override
  String tasksCouldNotReloadTheFile({required String error}) {
    return 'ファイルを再読み込みできません。$error';
  }

  @override
  String tasksLineWasKeptAsTextIt({required int n}) {
    return '$n行目はタスクや見出しとして認識できないため、テキストのまま残しました。';
  }

  @override
  String tasksLineHasAnUnrecognisedDueDate({required int n}) {
    return '$n行目の期限を認識できません。';
  }

  @override
  String get tasksParentNotFound => '先行タスクが見つかりません';

  @override
  String get tasksParentReferenceIsAmbiguous => '先行タスクの候補が複数あります';

  @override
  String get tasksNoParentInThisSection => 'このセクションに先行タスクがありません';

  @override
  String get tasksCircularDependency => 'タスクの依存関係が循環しています';

  @override
  String tasksLine({required int n, required String warning}) {
    return '$n行目：$warning';
  }

  @override
  String get tasksEnterANameOnOneLine => '名前は1行で入力してください。';

  @override
  String get tasksThereAreThreeHeadingLevels => '見出しは3階層までです。';

  @override
  String taskCount({required int n}) {
    return 'タスク$n件';
  }

  @override
  String get tasksNothingLeftToTickOff => '完了にできるタスクはありません';

  @override
  String taskCompletedCount({required int n}) {
    return 'タスク$n件を完了にしました';
  }

  @override
  String taskDeletedCount({required int n}) {
    return 'タスク$n件を削除しました';
  }

  @override
  String taskMoveCount({required int n}) {
    return 'タスク$n件の移動先';
  }

  @override
  String get tasksNewFolder => '新しいフォルダ';

  @override
  String get tasksMakeOneAndMoveTheTasks => 'フォルダを作成してタスクを移動';

  @override
  String taskMovedCount({required int n, required String name}) {
    return 'タスク$n件を「$name」に移動しました';
  }

  @override
  String get tasksEnterANameThatNoOther => '同じ名前のリストがあります。';

  @override
  String get taskInvalidFolderName => '名前は1行で入力してください。等号は使えません。';

  @override
  String get tasksPutItInside => '作成先';

  @override
  String get tasksNothingMakeItANewList => '新しいリストとして作成';

  @override
  String tasksNewListNamed({required String name}) {
    return '新しいリスト：$name';
  }

  @override
  String tasksLocation({required String path}) {
    return '作成先：$path';
  }

  @override
  String get tasksCreateAndMove => '作成して移動';

  @override
  String tasksCouldNotReopenTheFile({required String error}) {
    return 'ファイルを開き直せません。$error';
  }

  @override
  String get tasksEditFile => 'ファイルを編集';

  @override
  String get tasksSaveChanges => '変更を保存';

  @override
  String get tasksAddList => 'リストを追加';

  @override
  String get tasksAddFolder => 'フォルダを追加';

  @override
  String get tasksAddSubfolder => 'サブフォルダを追加';

  @override
  String get commonCreate => '作成';

  @override
  String get tasksRenameList => 'リスト名を変更';

  @override
  String get tasksRenameFolder => 'フォルダ名を変更';

  @override
  String get commonRename => '名前を変更';

  @override
  String tasksDelete({required String name}) {
    return '「$name」を削除しますか？';
  }

  @override
  String tasksThisIsEmpty({required String kind}) {
    return 'この$kindは空です。';
  }

  @override
  String tasksThisAlsoDeletesTheFoldersAnd({required int n}) {
    return '中のタスク$n件とフォルダも削除します。';
  }

  @override
  String tasksDeleteOrKeep({required int n, required String parent}) {
    return '中にタスクが$n件あります。「$parent」に移して残しますか？ それとも一緒に削除しますか？';
  }

  @override
  String get tasksKeepTasks => 'タスクを残す';

  @override
  String get tasksDeleteAll => 'すべて削除';

  @override
  String get tasksAll => 'すべてのタスク';

  @override
  String get tasksUpcoming => '期限が近い';

  @override
  String get tasksCompleted => '完了済み';

  @override
  String get tasksYourLists => 'マイリスト';

  @override
  String get tasksAllLists => 'すべてのリスト';

  @override
  String get tasksOpenATextFile => 'テキストファイルを開く';

  @override
  String get tasksCreateATextFile => 'テキストファイルを作成';

  @override
  String get tasksUndoLastChange => '直前の変更を元に戻す';

  @override
  String get tasksStopSelecting => '選択を終了';

  @override
  String commonSelected({required int n}) {
    return '$n件選択中';
  }

  @override
  String get tasksMoveToFolder => 'フォルダに移動';

  @override
  String get tasksMarkDone => '完了にする';

  @override
  String get tasksDeleteSelected => '選択した項目を削除';

  @override
  String get tasksLists => 'リスト';

  @override
  String get tasksReloadFile => 'ファイルを再読み込み';

  @override
  String get tasksToDo => '未完了';

  @override
  String get tasksWaiting => '待機中';

  @override
  String get tasksDone => '完了';

  @override
  String get tasksFindATask => 'タスクを検索…';

  @override
  String fileNoteCount({required int n}) {
    return 'ファイルに関するお知らせ$n件';
  }

  @override
  String get tasksFileNotes => 'ファイルに関するお知らせ';

  @override
  String get tasksUnsavedPreview => '未保存のプレビュー';

  @override
  String get tasksNoTasksInThisView => 'タスクはありません';

  @override
  String get tasksNoMatchingTasks => '該当するタスクはありません。';

  @override
  String get tasksSearchLooksAtTaskTitlesAnd => 'タスク名と見出しを検索できます。';

  @override
  String tasksAfter({required String title}) {
    return '「$title」の完了後';
  }

  @override
  String tasksReminderDated({required String date}) {
    return 'リマインダー・$date';
  }

  @override
  String get tasksNotDone => '未完了';

  @override
  String get commonUnselect => '選択を解除';

  @override
  String get commonSelect => '選択';

  @override
  String get tasksMarkNotDone => '未完了に戻す';

  @override
  String tasksAddIn({required String kind, required String name}) {
    return '「$name」に$kindを追加';
  }

  @override
  String tasksOptionsFor({required String name}) {
    return '「$name」のオプション';
  }

  @override
  String get tasksDeleteList => 'リストを削除';

  @override
  String get tasksDeleteFolder => 'フォルダを削除';

  @override
  String get tasksTheFileChangedOutsideTheApp =>
      '別の場所でファイルが変更されました。再読み込みしてから操作してください。';

  @override
  String get commonTomorrow => '明日';

  @override
  String get commonYesterday => '昨日';

  @override
  String tasksTime({required String label}) {
    return '$labelの時刻';
  }

  @override
  String get tasksTheTimeIsSavedWithThe => '時刻のみ保存します。通知は届きません。';

  @override
  String get commonNone => 'なし';

  @override
  String tasksClear({required String label}) {
    return '$labelを解除';
  }

  @override
  String get commonChooseFolder => 'フォルダを選択';

  @override
  String get tasksNewList => '新しいリスト';

  @override
  String get tasksNewSubfolder => '新しいサブフォルダ';

  @override
  String get tasksEnterATitleWithoutSemicolonsOr => 'タイトルに半角セミコロンや改行は使えません。';

  @override
  String get tasksCouldNotSavePleaseTryAgain => '保存できませんでした。もう一度お試しください。';

  @override
  String get tasksAddTask => 'タスクを追加';

  @override
  String get tasksEditTask => 'タスクを編集';

  @override
  String get tasksDescription => '説明';

  @override
  String get tasksNotesLinksDetails => 'メモ、リンク、詳細など…';

  @override
  String get tasksWhereThisTaskGoes => 'タスクの保存先';

  @override
  String get tasksMoveThisTaskToAnotherFolder => '別のフォルダに移動';

  @override
  String get tasksDue => '期限';

  @override
  String get tasksReminder => 'リマインダー';

  @override
  String get tasksStars => '優先度';

  @override
  String tasksStarCount({required int n}) {
    return '星$n個';
  }

  @override
  String get tallyYourTallyFileIsMissing => 'Tally のファイルが見つかりません。';

  @override
  String get tallyEnterANumberSuchAs2 => '2 や 0.5 などの数値を入力してください。';

  @override
  String get tallyInvalidAmount => '無効な数値です';

  @override
  String get tallyInvalidCounter => '無効なカウンターです';

  @override
  String get tallyUpdateCalicoToOpenThisTally =>
      'この Tally ファイルを開くには calico を更新してください。元のファイルは残っています。';

  @override
  String get tallyCannotReadTheTallyFileIt =>
      'Tally のファイルを読み込めません。元のファイルは残っています。';

  @override
  String get tallyAddCounter => 'カウンターを追加';

  @override
  String get tallyNoCountersYet => 'カウンターはありません';

  @override
  String tallyToday({required String amount}) {
    return '今日 $amount';
  }

  @override
  String tallySubtract({required String amount}) {
    return '$amountを引く';
  }

  @override
  String tallyAdd({required String amount}) {
    return '$amountを足す';
  }

  @override
  String get tallyEnterAnAmount => '数値を入力してください。';

  @override
  String get tallyDeleteCounter => 'カウンターを削除しますか？';

  @override
  String tallyAndItsEntireHistoryWillBe({required String name}) {
    return '「$name」とその履歴をすべて削除します。';
  }

  @override
  String get tallyThisCounterWasDeleted => 'このカウンターは削除されました';

  @override
  String get tallyAllTime => '累計';

  @override
  String get tallyTakeAway => '引く';

  @override
  String get tallyThisWeek => '今週';

  @override
  String get tallyThisMonth => '今月';

  @override
  String get tallyDeletedAChange => '履歴を1件削除しました';

  @override
  String get tallyEnterAName => '名前を入力してください。';

  @override
  String get tallyTheStepMustBeMoreThan => '増減幅は0より大きい数値にしてください。';

  @override
  String get tallyEditCounter => 'カウンターを編集';

  @override
  String get tallyStepSize => '増減幅';

  @override
  String get tallyUnitOptional => '単位（任意）';

  @override
  String get tallyEditChange => '履歴を編集';

  @override
  String get tallyAmount => '数値';

  @override
  String get tallyEnterAnAmountOrDeleteThe => '数値を入力するか、この履歴を削除してください。';

  @override
  String get sharedInvalidDate => '無効な日付です';

  @override
  String get sharedInvalidTimestamp => '無効なタイムスタンプです';

  @override
  String sharedH({required String hours}) {
    return '$hours時間';
  }

  @override
  String sharedMin({required String minutes}) {
    return '$minutes分';
  }

  @override
  String sharedS({required String s}) {
    return '彩度 $s%';
  }

  @override
  String sharedL({required String l}) {
    return '明度 $l%';
  }

  @override
  String get sharedSaturationAndLightness => '彩度と明度';

  @override
  String colourDescription({required String l, required String s}) {
    return '彩度$sパーセント、明度$lパーセント';
  }

  @override
  String get sharedHue => '色相';

  @override
  String sharedDegrees({required String h}) {
    return '$h度';
  }

  @override
  String get kronoTapBlocksToSelect => 'マスをタップして選択';

  @override
  String kronoBlockSelection({required int n}) {
    return '$nマス選択中・タグを選んでください';
  }

  @override
  String get kronoAlsoSelectEveryBlockBetweenThe => '最初と最後のマスの間も選択';

  @override
  String get kronoRange => '範囲選択';

  @override
  String get kronoSelectTheWholeDay => '1日分を選択';

  @override
  String get kronoAll => 'すべて';

  @override
  String get kronoCancelSelection => '選択を解除';

  @override
  String get kronoEraser => '消しゴム';

  @override
  String get travelTransit => '移動';

  @override
  String get travelTapWhenYouLeave => '出発する時刻をタップ';

  @override
  String get travelSetUp => '設定する';

  @override
  String get travelFlight => '飛行機';

  @override
  String get travelTrain => '電車';

  @override
  String get travelBus => 'バス';

  @override
  String get travelBoat => '船';

  @override
  String get travelCar => '車';

  @override
  String get travelOther => 'その他';

  @override
  String get travelFrom => '出発地';

  @override
  String get travelTo => '目的地';

  @override
  String get travelWhereTo => 'どこへ？';

  @override
  String get travelWhereFrom => 'どこから？';

  @override
  String get travelCity => '都市';

  @override
  String get travelSameTime => '時差なし';

  @override
  String get travelDifference => '時差';

  @override
  String get travelFlightTime => '飛行時間';

  @override
  String get travelTime => '移動時間';

  @override
  String get travelNotSet => '未設定';

  @override
  String get travelLeaves => '出発';

  @override
  String get travelTimeZone => 'タイムゾーン';

  @override
  String get travelLands => '到着';

  @override
  String get travelArrives => '到着';

  @override
  String get travelLess => '減らす';

  @override
  String get travelMore => '増やす';

  @override
  String get travelEarlier => '早める';

  @override
  String get travelLater => '遅らせる';

  @override
  String get travelRemove => '削除';

  @override
  String get travelDone => '完了';

  @override
  String travelHoursMinutes({required String hours, required int minutes}) {
    return '$hours$minutes分';
  }

  @override
  String travelRoute({required String from, required String to}) {
    return '$fromから$to';
  }

  @override
  String travelInZone({required String place, required String zone}) {
    return '$place、$zone';
  }

  @override
  String travelDates({required String from, required String to}) {
    return '$from〜$to';
  }

  @override
  String travelAfterLeaving({required String time, required String tag}) {
    return '出発から$time、$tag';
  }

  @override
  String travelUse({required String name}) {
    return '「$name」を使う';
  }

  @override
  String get travelClash => '別の移動と重なっています。';

  @override
  String get kronoInvalidEventHeader => 'イベントのヘッダーが無効です';

  @override
  String get kronoInvalidSlot => '無効な時間枠です';

  @override
  String get kronoUnknownChange => '不明な変更です';

  @override
  String get kronoEmptyEvent => 'イベントが空です';

  @override
  String kronoCannotReadTheOriginalIsUnchanged({required String name}) {
    return '$name を読み込めません。元のファイルは残っています。';
  }

  @override
  String get kronoEveryday => '日常';

  @override
  String get kronoSleep => '睡眠';

  @override
  String get kronoWork => '仕事';

  @override
  String get kronoFood => '食事';

  @override
  String get presetMove => '運動';

  @override
  String get kronoLife => '暮らし';

  @override
  String get kronoRest => '休息';

  @override
  String get kronoFocus => '集中';

  @override
  String get kronoDeepWork => '集中作業';

  @override
  String get kronoLearning => '勉強';

  @override
  String get kronoCreating => '創作';

  @override
  String get kronoAdmin => '雑務';

  @override
  String get kronoBreak => '小休憩';

  @override
  String get fileThisFileChangedOutsideTheApp =>
      '別の場所でファイルが変更されました。再読み込みしてから保存してください。';

  @override
  String get fileFileError => 'ファイルエラーです。';

  @override
  String fileTheSystemRefusedTheRequest({required String code}) {
    return 'システムがリクエストを拒否しました（$code）。';
  }

  @override
  String get fileTheFileIsNotInA => 'このファイル形式には対応していません。';

  @override
  String get fileInvalidRelativeDataPath => 'データの相対パスが無効です';

  @override
  String get fileDataFolderIsUnavailable => 'データフォルダを開けません';

  @override
  String get fileRefusingToRemoveALink => 'リンクは削除できません';

  @override
  String get fileThatPictureIsLargerThan20 => '画像が20 MBを超えています。';

  @override
  String get fileChooseAJPEGPNGWebPGIF =>
      'JPEG、PNG、WebP、GIF、BMP のいずれかの画像を選んでください。';

  @override
  String get reminderTitle => 'Kronoblok 記録リマインダー';

  @override
  String reminderBody({required String time}) {
    return '$time以降の活動を記録してください。';
  }

  @override
  String reminderMinutes({required int n}) {
    return '$n分';
  }

  @override
  String get reminder1Hour => '1時間';

  @override
  String reminderHours({required String hours}) {
    return '$hours時間';
  }

  @override
  String reminderNextDate({required String date, required String time}) {
    return '次の通知は$dateの$timeごろです';
  }

  @override
  String get reminderReminders => 'リマインダー';

  @override
  String get reminderANudgeToFillInWhat => '定期的に記録を促す';

  @override
  String reminderEvery({required String interval}) {
    return '$intervalごと';
  }

  @override
  String reminderH({required int n}) {
    return '$n時間';
  }

  @override
  String get reminder30Minutes => '30分';

  @override
  String get reminder24Hours => '24時間';

  @override
  String get reminderNotificationsAreOffForCalicoReminders =>
      'calico の通知がオフになっているため、リマインダーが届きません。';

  @override
  String get reminderOpenNotificationSettings => '通知設定を開く';

  @override
  String get reminderOnThisComputerRemindersWorkWhile =>
      'calico の起動中のみ通知が届きます。最小化していても届きます。';

  @override
  String get fileCannotReadTheKronoblokDatabaseThe =>
      'Kronoblok のデータを読み込めません。元のファイルは残っています。';

  @override
  String get fileUnsupportedKronoblokFormatTheFilesHave =>
      'この Kronoblok 形式には対応していません。元のファイルはすべて残っています。';

  @override
  String fileCannotReadKronoblokDataForThe({required String month}) {
    return 'Kronoblok の$monthのデータを読み込めません。元のファイルは残っています。';
  }

  @override
  String get fileTheMonthlyDataPathIsNot => '月別データの保存先がフォルダではありません。';

  @override
  String get fileMonthlyHistoryExistsButItsSettings =>
      '月別の記録はありますが、設定ファイルが見つかりません。先に設定ファイルを復元してください。';

  @override
  String get fileAMonthlyHistoryFileIsMissing =>
      '月別の記録ファイルが見つかりません。復元してから続けてください。';

  @override
  String get fileYourDataFileIsMissingChoose =>
      'データファイルが見つかりません。保存先のフォルダを選び直してください。';

  @override
  String get fileYourDataFileIsMissing => 'データファイルが見つかりません。';

  @override
  String get fileOpenADataFileFirst => '先にデータファイルを開いてください。';

  @override
  String get fileAnActivityEditMustStayWithin => '一度に編集できるのは同じ月の記録だけです。';

  @override
  String get homeTheme => 'テーマ';

  @override
  String get homeOnePaletteForAllSixTools => 'すべてのツールに適用されます。';

  @override
  String homeWhichFileShouldOpen({required String app}) {
    return '$app でどのファイルを開きますか？';
  }

  @override
  String get homeSeveralFilesWereFoundYourChoice =>
      'ファイルが複数あります。次回もこのフォルダでは選択したファイルを開きます。';

  @override
  String get homeKronoblok => '30分単位の行動記録';

  @override
  String get homePlainTasks => 'やることリスト';

  @override
  String get homeMochaList => '読書・鑑賞記録';

  @override
  String get homeDaymark => 'カウントダウン';

  @override
  String get homeTally => 'カウンター';

  @override
  String get homeMeigen => '名言を残そう！';

  @override
  String get homeNotChosenYet => '未選択';

  @override
  String get homeYourFilesStayInYourFolder => 'データはテキストと JSON 形式で保存されます。';

  @override
  String get homeHome => 'ホーム';

  @override
  String get homeMenu => 'メニュー';

  @override
  String get homeChooseWhereYourDataLives => 'データフォルダを選択';

  @override
  String get storageIntro => 'ツールごとにファイルを保存します。同期中のフォルダも使えます。';

  @override
  String get homeChooseDataFolder => 'データフォルダを選択';

  @override
  String get homeDismiss => '閉じる';

  @override
  String get homeChangeFolder => 'フォルダを変更';

  @override
  String get homeReloadFolder => 'フォルダを再読み込み';

  @override
  String get homeNoFolderChosen => 'フォルダが未選択です';

  @override
  String get homeChooseTheFolderWithYourData => 'データのあるフォルダか空のフォルダを選択してください。';

  @override
  String get homeThisFolderIsEmpty => 'このフォルダは空です';

  @override
  String get storageFirstUse => 'ツールを初めて開くとファイルが作成されます。';

  @override
  String get themeLavenderHaze => 'ラベンダーの霞';

  @override
  String get themePaleLilacAndDeepVioletDreamy => '薄紫・濃い紫';

  @override
  String get themeDesertRose => '砂漠のバラ';

  @override
  String get themeDustyRoseAndBurgundySoftAnd => 'くすみピンク・ワインレッド';

  @override
  String get themeOceanDepths => '深い海';

  @override
  String get themeCalmNavyAndTealSeriousFocused => 'ネイビー・青緑';

  @override
  String get themeSunsetBoulevard => 'サンセット大通り';

  @override
  String get themeWarmOrangeAndSandEnergetic => 'オレンジ・サンドベージュ';

  @override
  String get themeForestCanopy => '木々の下で';

  @override
  String get themeDeepGreensOnIvoryQuietEarthy => '深緑・アイボリー';

  @override
  String get themeModernMinimalist => 'グレースケール';

  @override
  String get themeGreysOnlyVeryCleanLittlePersonality => 'グレースケール';

  @override
  String get themeGoldenHour => '黄金のひととき';

  @override
  String get themeMustardAndChocolateCosyAutumnal => 'マスタード・こげ茶';

  @override
  String get themeArcticFrost => '北極の霜';

  @override
  String get themeIcyBlueAndSteelCrispClinical => 'アイスブルー・スチールグレー';

  @override
  String get themeBotanicalGarden => '植物園';

  @override
  String get themeFernMarigoldTerracottaLively => '緑・山吹色・テラコッタ';

  @override
  String get themeTechInnovation => 'エレクトリックブルー';

  @override
  String get themeDarkWithElectricBlueBoldTechy => 'ダーク・青';

  @override
  String get themeMidnightGalaxy => '真夜中の銀河';

  @override
  String get themeDeepPurpleDarkModeDramatic => 'ダーク・紫';

  @override
  String get themePebblePaper => '小石と紙';

  @override
  String get themeCreamInkAndAWarmClay => '生成り・墨色・テラコッタ';

  @override
  String get themeMidnightMocha => '真夜中のモカ';

  @override
  String get themeDesertRoseAfterDarkForNight => '砂漠のバラのダーク版';

  @override
  String get themeSageNotebook => 'セージの手帳';

  @override
  String get themeSoftGreensLikeAPaperPlanner => 'セージグリーン';

  @override
  String get themePaperInk => '紙と墨';

  @override
  String get themeBlackAndWhiteWithOneRed => '黒・白・赤';

  @override
  String get themeCitrusGrove => '柑橘の庭';

  @override
  String get themeSunnyCreamAndOrangeCheerful => 'クリーム色・オレンジ';

  @override
  String get themeNordicFjord => '北欧のフィヨルド';

  @override
  String get themeMistyBlueGreyAndSlateCool => 'ブルーグレー・スレートグレー';

  @override
  String get sharedClearSearch => '検索をクリア';

  @override
  String get sharedRetry => '再試行';

  @override
  String get sharedBack => '戻る';

  @override
  String get sharedLegacyFilesConflictAllOriginalsAre =>
      '旧バージョンのファイルが競合しています。元のファイルは残っています。';

  @override
  String get sharedYourTasksFileIsMissing => 'タスクのファイルが見つかりません。';

  @override
  String get language => '言語';

  @override
  String get languageSystem => '端末の設定に合わせる';

  @override
  String get languageNote => '表示言語のみ変更します。';

  @override
  String get listNoun => 'リスト';

  @override
  String get folderNoun => 'フォルダ';

  @override
  String get subfolderNoun => 'サブフォルダ';

  @override
  String get taskOverdue => '期限切れ';

  @override
  String taskOverdueDate({required String date}) {
    return '期限切れ・$date';
  }

  @override
  String taskDueDate({required String date}) {
    return '期限・$date';
  }

  @override
  String get taskUnknownParent => '先行タスクが不明です';

  @override
  String get taskAfterUnknown => '先行タスク待ち（参照先が不明です）';

  @override
  String get slotEmpty => '未記入';

  @override
  String slotDescription({
    required String end,
    required String start,
    required String tag,
  }) {
    return '$startから$end、$tag';
  }

  @override
  String get reminderChannel => 'Kronoblok のリマインダー';

  @override
  String get reminderChannelBody => '定期的に記録の時間をお知らせします。';

  @override
  String reminderToday({required String time}) {
    return '次の通知は今日の$timeごろです';
  }

  @override
  String reminderTomorrow({required String time}) {
    return '次の通知は明日の$timeごろです';
  }

  @override
  String nextLineToday({required String time}) {
    return '次回の投稿：$time以降';
  }

  @override
  String nextLineTomorrow({required String time}) {
    return '次回の投稿：明日$time以降';
  }

  @override
  String get daymarkWidgetList => 'Daymark 一覧';

  @override
  String get daymarkDate => '日付';

  @override
  String get daymarkLast => '前回';

  @override
  String get tallyAddButton => '足す';

  @override
  String get moveAction => '移動';

  @override
  String tallyMeasure({required String amount, required String unit}) {
    return '$amount$unit';
  }

  @override
  String get daymarkTodayOne => '今日・1日目';

  @override
  String daymarkTime({required String date, required String time}) {
    return '$date $time';
  }

  @override
  String durationMixed({required String days, required String hours}) {
    return '$days日$hours時間';
  }

  @override
  String durationHoursMinutes({
    required String hours,
    required String minutes,
  }) {
    return '$hours時間$minutes分';
  }

  @override
  String get noRating => '評価なし';

  @override
  String get expand => '展開';

  @override
  String get collapse => '折りたたむ';

  @override
  String get fold => '折りたたむ';

  @override
  String get untracked => '未記録';

  @override
  String restoredTitle({required String title}) {
    return '「$title」を戻しました';
  }

  @override
  String archivedTitle({required String title}) {
    return '「$title」をアーカイブしました';
  }

  @override
  String get archivePage => 'アーカイブ一覧';

  @override
  String moveTreeExpand({required String name}) {
    return '「$name」を展開';
  }

  @override
  String moveTreeCollapse({required String name}) {
    return '「$name」を折りたたむ';
  }

  @override
  String folderAdd({required String name}) {
    return '「$name」にフォルダを追加';
  }

  @override
  String subfolderAdd({required String name}) {
    return '「$name」にサブフォルダを追加';
  }

  @override
  String get taskListEmpty => 'このリストは空です。';

  @override
  String get taskFolderEmpty => 'このフォルダは空です。';

  @override
  String get tasksHeading => 'タスク';

  @override
  String get widgetAddTaskButton => 'タスクを追加';

  @override
  String get reminderOff => '通知をオフにする';

  @override
  String timeLeft({required String duration}) {
    return 'あと$duration';
  }

  @override
  String get languageEnglish => 'English (UK)';

  @override
  String get languageChinese => '简体中文';

  @override
  String get languageJapanese => '日本語';

  @override
  String get widgetDescription =>
      '「今日の予定」や Plain Tasks のフォルダでタスクを追加・完了したり、MochaList を確認したりできます。';

  @override
  String get daymarkWidgetDescription => '指定日までの日数または経過日数を表示します。';

  @override
  String get daymarkListWidgetDescription => '選んだ順に記録を表示します。';

  @override
  String get meigenWidgetDescription => '名言をランダムに1件表示します。';

  @override
  String get widgetOpenCalico => 'calico を開く';

  @override
  String get widgetChooseFolder => 'リストまたはフォルダを選択';

  @override
  String get widgetSetup => 'calico でデータフォルダを選択してください。';

  @override
  String get widgetDaysLeft => '日後';

  @override
  String get widgetDayLeft => '日後';

  @override
  String get widgetDaysAgo => '日前';

  @override
  String get widgetDayAgo => '日前';

  @override
  String widgetPickPosition({required int n}) {
    return '$n番目';
  }

  @override
  String get calendarMonShort => '月';

  @override
  String get calendarMonFull => '月曜日';

  @override
  String get calendarTueShort => '火';

  @override
  String get calendarTueFull => '火曜日';

  @override
  String get calendarWedShort => '水';

  @override
  String get calendarWedFull => '水曜日';

  @override
  String get calendarThuShort => '木';

  @override
  String get calendarThuFull => '木曜日';

  @override
  String get calendarFriShort => '金';

  @override
  String get calendarFriFull => '金曜日';

  @override
  String get calendarSatShort => '土';

  @override
  String get calendarSatFull => '土曜日';

  @override
  String get calendarSunShort => '日';

  @override
  String get calendarSunFull => '日曜日';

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
  String get daymarkReset => 'リセット';

  @override
  String get daymarkResettable => 'リセットを許可';

  @override
  String daymarkResetDone({required String title}) {
    return '「$title」をリセットしました';
  }

  @override
  String get daymarkMoreOften => '間隔を短くする';

  @override
  String get daymarkLessOften => '間隔を長くする';

  @override
  String get daymarkShowAs => '表示形式';

  @override
  String get daymarkStyleNumber => '数字';

  @override
  String get daymarkStyleBar => 'バー';

  @override
  String get daymarkStyleBlocks => 'ブロック';

  @override
  String get daymarkDaily => '毎日';

  @override
  String get daymarkWeekly => '毎週';

  @override
  String get daymarkUnitSeconds => '秒';

  @override
  String get daymarkUnitMinutes => '分';

  @override
  String get daymarkUnitHours => '時間';

  @override
  String get daymarkUnitDays => '日';

  @override
  String get daymarkUnitWeeks => '週';

  @override
  String get daymarkUnitYears => '年';

  @override
  String daymarkEveryDays({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n日ごと',
      one: '毎日',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryWeeks({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n週間ごと',
      one: '毎週',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryMonths({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$nか月ごと',
      one: '毎月',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryYears({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n年ごと',
      one: '毎年',
    );
    return '$_temp0';
  }

  @override
  String daymarkEveryWeekday({required String days}) {
    return '毎週$days';
  }

  @override
  String daymarkEveryWeeksOn({required int n, required String days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n週間ごと',
      one: '毎週',
    );
    return '$_temp0（$days）';
  }

  @override
  String daymarkWeekdayList({required String days, required String last}) {
    return '$days・$last';
  }

  @override
  String get emojiChoose => '絵文字を選択';

  @override
  String get emojiSearch => '検索';

  @override
  String get emojiNoneFound => '該当する絵文字はありません';

  @override
  String get emojiNone => '絵文字なし';

  @override
  String get emojiSmileys => '顔';

  @override
  String get emojiPeople => '人';

  @override
  String get emojiNature => '動物と自然';

  @override
  String get emojiFood => '食べ物と飲み物';

  @override
  String get emojiPlaces => '場所と天気';

  @override
  String get emojiActivities => 'アクティビティ';

  @override
  String get emojiObjects => '物';

  @override
  String get emojiSymbols => '記号';

  @override
  String get meigenLook => '絵文字・色・柄';

  @override
  String get meigenPattern => '柄';

  @override
  String get meigenNoPattern => '無地';

  @override
  String get patternDots => '水玉';

  @override
  String get patternStripes => 'ストライプ';

  @override
  String get patternGrid => '方眼';

  @override
  String get patternWaves => '波模様';

  @override
  String get patternConfetti => '紙吹雪';

  @override
  String daymarkSecondsUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '秒後');
    return '$_temp0';
  }

  @override
  String daymarkSecondsSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '秒前');
    return '$_temp0';
  }

  @override
  String daymarkMinutesUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '分後');
    return '$_temp0';
  }

  @override
  String daymarkMinutesSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '分前');
    return '$_temp0';
  }

  @override
  String daymarkHoursUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '時間後');
    return '$_temp0';
  }

  @override
  String daymarkHoursSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '時間前');
    return '$_temp0';
  }

  @override
  String daymarkWeeksUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '週間後');
    return '$_temp0';
  }

  @override
  String daymarkWeeksSince({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '週間前');
    return '$_temp0';
  }

  @override
  String daymarkWeeksDaysUntil({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '週間$days日後',
    );
    return '$_temp0';
  }

  @override
  String daymarkWeeksDaysSince({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '週間$days日前',
    );
    return '$_temp0';
  }

  @override
  String daymarkYearsUntil({required int n}) {
    String _temp0 = intl.Intl.pluralLogic(n, locale: localeName, other: '年後');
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
      other: '年$days日後',
    );
    return '$_temp0';
  }

  @override
  String daymarkYearsDaysSince({required int n, required int days}) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '年$days日前',
    );
    return '$_temp0';
  }
}
