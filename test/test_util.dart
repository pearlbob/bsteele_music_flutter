import 'package:bsteele_music_flutter/util/song_update_service.dart';
import 'package:bsteele_music_lib/app_logger.dart';
import 'package:bsteele_music_lib/songs/key.dart' as musical_key;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _TextFieldFinder extends MatchFinder {
  _TextFieldFinder(this._valueKeyString);

  @override
  String get description => '_TextFieldFinder: $_valueKeyString';

  @override
  bool matches(Element candidate) {
    logger.t('candidate: ${candidate.widget.runtimeType} ${candidate.widget.key}');
    if (candidate.widget is TextField) {
      return (candidate.widget.key is ValueKey && (candidate.widget.key as ValueKey).value == _valueKeyString);
    }
    return false;
  }

  final String _valueKeyString;
}

// class _TextFieldByAppKeyFinder extends MatchFinder {
//   _TextFieldByAppKeyFinder();
//
//   @override
//   String get description => '_TextFieldFinder: ';
//
//   @override
//   bool matches(Element candidate) {
//     // logger.t(
//     //     'candidate: ${candidate.widget.runtimeType}, key: ${candidate.widget.key.runtimeType} ${candidate.widget.key},'
//     //     ' match value: $_appKey');
//     // if (candidate.widget is TextField) {
//     //   return (candidate.widget.key is ValueKey<String> &&
//     //       (candidate.widget.key as ValueKey<String>).value == _appKey.name);
//     // }
//     return false;
//   }
//
//   // final AppKeyEnum _appKey;
// }

class _TextValueKeyFinder extends MatchFinder {
  _TextValueKeyFinder(this._valueKeyString);

  @override
  String get description => '_TextValueKeyFinder: $_valueKeyString';

  @override
  bool matches(Element candidate) {
    return (candidate.widget is Text &&
        (candidate.widget as Text).data != null &&
        candidate.widget.key is ValueKey &&
        (candidate.widget.key as ValueKey).value == _valueKeyString);
  }

  final String _valueKeyString;
}

// class _TextByAppKeyFinder extends MatchFinder {
//   _TextByAppKeyFinder();
//
//   @override
//   String get description => '_TextValueKeyFinder: _appKey';
//
//   @override
//   bool matches(Element candidate) {
//     // if (candidate.widget is Text) {
//     //   logger.i('_TextByAppKeyFinder(): $_appKey match?: ${candidate.widget.key.runtimeType} $candidate');
//     // }
//     return (candidate.widget is Text &&
//         (candidate.widget as Text).data != null &&
//         candidate.widget.key is ValueKey<String>
//         // &&
//         // (candidate.widget.key as ValueKey<String>).value == _appKey.name
//     );
//   }
//
//   // final AppKeyEnum _appKey;
// }

class _TextValueKeyContainsFinder extends MatchFinder {
  _TextValueKeyContainsFinder(this._valueKeyString) : super(skipOffstage: false);

  @override
  String get description => '_TextValueKeyContainsFinder: $_valueKeyString';

  @override
  bool matches(Element candidate) {
    return (candidate.widget.key is ValueKey<String> &&
        (candidate.widget.key as ValueKey<String>).value.toString().contains(_valueKeyString));
  }

  final String _valueKeyString;
}

class _TextContainsFinder extends MatchFinder {
  _TextContainsFinder(this._value) : super(skipOffstage: false);

  @override
  String get description => '_TextContainsFinder: $_value';

  @override
  bool matches(Element candidate) {
    return (candidate.widget is Text &&
        (candidate.widget as Text).data != null &&
        (candidate.widget as Text).data!.contains(_value));
  }

  final String _value;
}

class DropDownFinder extends MatchFinder {
  DropDownFinder(this._valueKeyString);

  @override
  String get description => '_DropDownFinder: $_valueKeyString';

  @override
  bool matches(Element candidate) {
    return (candidate.widget is DropdownButton &&
        candidate.widget.key is ValueKey &&
        (candidate.widget.key as ValueKey).value == _valueKeyString);
  }

  final String _valueKeyString;
}

class DropDownFinderByAppKey extends MatchFinder {
  DropDownFinderByAppKey();

  @override
  String get description => 'DropDownFinderByAppKey: _appKey';

  @override
  bool matches(Element candidate) {
    logger.t('DropDownFinderByAppKey(): try $candidate');
    return (candidate.widget is DropdownButton &&
        candidate.widget.key is ValueKey<String> &&
        (candidate.widget.key as ValueKey<String>).value.startsWith('_appKey.name')); //  fixme
  }

  // final AppKeyEnum _appKey;
}

class Find {
  static TextField findTextField(String valueKeyString) {
    var textFieldFinder = _TextFieldFinder(valueKeyString);
    expect(textFieldFinder, findsOneWidget);
    var ret = textFieldFinder.evaluate().last.widget as TextField;
    expect(ret.controller, isNotNull);
    return ret;
  }

  // static TextField findTextFieldByAppKey(AppKeyEnum appKeyEnum) {
  //   var textFieldFinder = _TextFieldByAppKeyFinder(appKeyEnum);
  //   expect(textFieldFinder, findsOneWidget);
  //   var ret = textFieldFinder.evaluate().last.widget as TextField;
  //   expect(ret.controller, isNotNull);
  //   return ret;
  // }

  static Text findValueKeyText(String valueKeyString) {
    var finder = _TextValueKeyFinder(valueKeyString);
    expect(finder, findsOneWidget);
    var ret = finder.evaluate().first.widget as Text;
    return ret;
  }

  // static Text findTextByAppKey(AppKeyEnum appKeyEnum) {
  //   var finder = _TextByAppKeyFinder(appKeyEnum);
  //   expect(finder, findsOneWidget);
  //   var ret = finder.evaluate().first.widget as Text;
  //   return ret;
  // }

  static List<Text> findTextContains(String value) {
    var finder = _TextContainsFinder(value);
    expect(finder, findsWidgets);
    List<Text> ret = [];
    for (var w in finder.evaluate()) {
      ret.add(w.widget as Text);
    }
    return ret;
  }

  static List<Widget> findValueKeyContains(String value, {bool findSome = true}) {
    var finder = _TextValueKeyContainsFinder(value);
    if (findSome) {
      expect(finder, findsWidgets);
    }
    List<Widget> ret = [];
    for (var w in finder.evaluate()) {
      ret.add(w.widget);
    }
    return ret;
  }

  static DropdownButton<musical_key.MajorKey> findDropDown(String valueKeyString) {
    var textFinder = DropDownFinder(valueKeyString);
    expect(textFinder, findsOneWidget);
    var ret = textFinder.evaluate().first.widget as DropdownButton<musical_key.MajorKey>;
    return ret;
  }

  // static DropdownButton<musical_key.MajorKey> findDropDownByAppKey(AppKeyEnum appKeyEnum) {
  //   var textFinder = DropDownFinderByAppKey(appKeyEnum);
  //   var ret = textFinder.evaluate().first.widget as DropdownButton<musical_key.MajorKey>;
  //   return ret;
  // }

  // static Widget findGlobalObjectKeyWidget(String valueKeyString) {
  //   var _textFinder = _GlobalObjectKeyFinder(valueKeyString);
  //   expect(_textFinder, findsOneWidget);
  //   return _textFinder.evaluate().first.widget;
  // }
}

class RegexpTextFinder extends MatchFinder {
  RegexpTextFinder(String regexpString) : _regExp = RegExp(regexpString);

  @override
  String get description => '_RegexpTextFinder: ${_regExp.pattern}';

  @override
  bool matches(Element candidate) {
    if (candidate.widget is Text) {
      var text = (candidate.widget as Text).data ?? '';
      RegExpMatch? m = _regExp.firstMatch(text);
      if (m != null) {
        logger.t(' matching: <$text>');
        return true;
      }
    }
    return false;
  }

  final RegExp _regExp;
}

testUtilShutdown(WidgetTester tester) async {
  //  wait for song update service to close
  AppSongUpdateService.close();
  if (AppSongUpdateService.delayMilliseconds > 0) {
    await tester.pumpAndSettle(Duration(seconds: AppSongUpdateService.delayMilliseconds));
  }
}
