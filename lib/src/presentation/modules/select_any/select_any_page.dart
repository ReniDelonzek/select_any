import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:msk_utils/msk_utils.dart';
import 'package:select_any/select_any.dart';

class InsertIntent extends Intent {
  const InsertIntent();
}

class SearchIntent extends Intent {
  const SearchIntent();
}

class ExportIntent extends Intent {
  const ExportIntent();
}

class DoneIntent extends Intent {
  const DoneIntent();
}

// ignore: must_be_immutable
class SelectAnyPage extends StatefulWidget {
  final SelectModel? _selectModel;
  Map? data;
  SelectAnyController? controller;
  late bool _showBackButton;

  SelectAnyPage(
    this._selectModel, {
    this.data,
    this.controller,
    bool? showBackButton,
  }) {
    _showBackButton = showBackButton ?? !UtilsPlatform.isAndroid;
  }

  @override
  _SelectAnyPageState createState() {
    return _SelectAnyPageState();
  }
}

class _SelectAnyPageState extends State<SelectAnyPage> {
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      new GlobalKey<RefreshIndicatorState>();

  late SelectAnyController _controller;

  // indica se está sendo usada a fonte alternativa ou nao
  bool fonteAlternativa = false;
  BuildContext? buildContext;

  bool get _isIOSWeb =>
      kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  bool get _isMobileWeb =>
      kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  bool get _isMobileDevice => UtilsPlatform.isMobile || _isMobileWeb;

  bool get _showInlineSearchBar => _isIOSWeb;

  void _initController() {
    _controller.typeDiplay = _isMobileDevice ? 1 : 2;
    _controller.confirmToLoadData = widget._selectModel!.confirmToLoadData;
    _controller.init(
        widget._selectModel!.title, widget._selectModel!, widget.data);
  }

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? SelectAnyController();
    _initController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget._selectModel!.openSearchAutomatically == true) {
        if (_controller.typeDiplay == 2) {
          _controller.focusNodeSearch.requestFocus();
        } else if (!_showInlineSearchBar) {
          _searchPressed();
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant SelectAnyPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null &&
        widget.controller != oldWidget.controller) {
      _controller = widget.controller!;
      _initController();
    }
  }

  @override
  void dispose() {
    _controller.dispose();

    /// Caso a pesquisa esteja ativa, desativa ela
    if (_controller.searchIcon.icon == Icons.close) {
      _searchPressed();
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.dynamicScreen) {
      if (MediaQuery.of(context).size.width > 800) {
        if (_controller.typeDiplay != 2) {
          _controller.typeDiplay = 2;
          if (_controller.searchIcon.icon == Icons.close) {
            _searchPressed();
          }
        }
      } else {
        if (_controller.typeDiplay != 1) {
          _controller.clearFilters(callDataSource: false);
          _controller.typeDiplay = 1;
          if (!(_controller.actualDataSource?.supportPaginate ?? false) &&
              _controller.loaded) {
            /// Caso a fonte nao suporte paginação, recarrega os dados
            /// Pois os dados carregados na tabela não são completos
            _controller.setCorretDataSource(offset: -1);
          }
        }
      }
    }
    if (!_controller.confirmToLoadData) {
      carregarDados();
    }
    return Shortcuts(
        shortcuts: <LogicalKeySet, Intent>{
          LogicalKeySet(LogicalKeyboardKey.escape): const DismissIntent(),
          LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyI):
              const InsertIntent(),
          LogicalKeySet(LogicalKeyboardKey.insert): const InsertIntent(),
          LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyF):
              const SearchIntent(),
          LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyL):
              const SearchIntent(),
          LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyD):
              const ExportIntent(),
          LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyS):
              const DoneIntent()
        },
        child: Actions(
            actions: <Type, Action<Intent>>{
              DismissIntent: CallbackAction<DismissIntent>(
                  onInvoke: (DismissIntent intent) {
                Navigator.pop(context);
                return;
              }),
              InsertIntent:
                  CallbackAction<InsertIntent>(onInvoke: (InsertIntent intent) {
                if (widget._selectModel!.buttons
                        ?.where((element) => element is ActionSelect)
                        .isNotEmpty ==
                    true) {
                  UtilsWidget.onAction(
                      context,
                      null,
                      null,
                      widget._selectModel!.buttons!
                              .firstWhere((element) => element is ActionSelect)
                          as ActionSelect,
                      widget.data,
                      _controller.reloadData,
                      _controller.actualDataSource);
                }
                return;
              }),
              SearchIntent:
                  CallbackAction<SearchIntent>(onInvoke: (SearchIntent intent) {
                if (_controller.typeDiplay == 1) {
                  _searchPressed();
                }
                _controller.focusNodeSearch.requestFocus();

                return;
              }),
              ExportIntent:
                  CallbackAction<ExportIntent>(onInvoke: (ExportIntent intent) {
                if (_controller.actualDataSource?.allowExport == true) {
                  _controller.export(context);
                }
                return;
              }),
              DoneIntent:
                  CallbackAction<DoneIntent>(onInvoke: (DoneIntent intent) {
                onDone();
                return;
              })
            },
            child: Focus(
                autofocus: !_isMobileDevice,
                child: Scaffold(
                  appBar: AppBar(
                    backgroundColor: _controller
                        .selectModel!.theme.appBarBackgroundColor,
                    centerTitle: _controller.selectModel!.theme.centerTitle,
                    title: Observer(builder: (_) {
                      if (!_showInlineSearchBar &&
                          _controller.searchIcon.icon == Icons.close &&
                          _controller.typeDiplay == 1) {
                        return _buildSearchField();
                      }
                      return _controller.appBarTitle ??
                          Text(widget._selectModel!.title);
                    }),
                    actions: [
                      Observer(builder: (_) {
                        if (_controller.typeDiplay == 1) {
                          return Container(
                            padding: _controller
                                .selectModel!.theme.paddingAppBarActions,
                            child: Row(children: [
                              IconButton(
                                  splashRadius: 24,
                                  onPressed: () {
                                    showDialogSorts(context);
                                  },
                                  icon: Icon(Icons.sort)),
                              if (!_showInlineSearchBar)
                                IconButton(
                                  splashRadius: 24,
                                  icon: _controller.searchIcon,
                                  onPressed: _searchPressed,
                                )
                            ]),
                          );
                        } else {
                          return Container(
                              padding: _controller
                                  .selectModel!.theme.paddingAppBarActions,
                              child: Row(children: _buildIconButtons()));
                        }
                      })
                    ],
                    automaticallyImplyLeading: false,
                    leading: _getMenuButton(),
                  ),
                  bottomNavigationBar: widget._selectModel!.typeSelect ==
                              TypeSelect.MULTIPLE &&
                          widget._selectModel!.bottomActionForTypeSelectMULTIPLE
                      ? BottomNavigationBar(
                          selectedItemColor:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.white
                                  : Colors.black,
                          onTap: (pos) {
                            onDone();
                          },
                          items: <BottomNavigationBarItem>[
                            BottomNavigationBarItem(
                                icon: SizedBox(), label: ''),
                            BottomNavigationBarItem(
                                icon: Icon(Icons.done), label: 'Concluído'),
                          ],
                        )
                      : null,
                  floatingActionButtonLocation:
                      FloatingActionButtonLocation.endDocked,
                  floatingActionButton: Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      direction: Axis.horizontal,
                      runAlignment: WrapAlignment.end,
                      children: _getFloatingActionButtons(),
                    ),
                  ),
                  backgroundColor:
                      _controller.selectModel!.theme.backgroundColor,
                  body: Builder(builder: (buildContext) {
                    this.buildContext = buildContext;
                    return _getBody();
                  }),
                ))));
  }

  void onDone() {
    Navigator.pop(context, _controller.selectedList.toList());
  }

  List<Widget> _buildIconButtons() {
    List<Widget> buttons = [];
    if (_controller.selectModel!.buttons != null) {
      for (ActionSelectBase action in _controller.selectModel!.buttons!) {
        if ((action.buttonPosition ??
                    widget._selectModel!.theme.defaultButtonPosition)
                .call((_controller.typeDiplay)) ==
            ButtonPosition.APPBAR) {
          buttons.add(action.build(ButtonPosition.APPBAR, () {
            UtilsWidget.onAction(
                context,
                null,
                null,
                action as ActionSelect,
                _controller.data,
                _controller.reloadData,
                _controller.actualDataSource);
          }));
        }
      }
    }
    return buttons;
  }

  /// Retorna o conteúdo principal da tela
  Widget _getBody() {
    return Observer(builder: (_) {
      Widget content() {
        if (_controller.typeDiplay == 2) {
          return Expanded(
              child: TableDataWidget(widget._selectModel!,
                  controller: _controller, loadData: false));
        } else {
          if (!_controller.confirmToLoadData == true) {
            return Expanded(child: _getListBuilder());
          } else {
            return Center(
                child: TextButton.icon(
                    icon: Icon(Icons.sync),
                    label: Text('Carregar dados'),
                    onPressed: () {
                      /// Aqui é vantagem usar o setState, pois toda a tela precisa ser recarregada
                      setState(() {
                        _controller.confirmToLoadData = false;
                        carregarDados();
                      });
                    }));
          }
        }
      }

      return Column(
        children: [
          if (_showInlineSearchBar && _controller.typeDiplay == 1)
            _buildInlineSearchBar(),
          widget._selectModel?.buildTopWidget?.call() ?? SizedBox(),
          content()
        ],
      );
    });
  }

  Widget _getListBuilder() {
    return Observer(builder: (_) {
      if (_controller.loading == true) {
        return new Center(child: new RefreshProgressIndicator());
      }
      if (_controller.error != null) {
        if (widget._selectModel!.alternativeDataSource != null &&
            _controller.actualDataSource !=
                widget._selectModel!.alternativeDataSource) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            //usa esse artefato para nao dar problema com o setstate
            _controller.loaded = false;

            setState(() async {
              _controller.actualDataSource =
                  widget._selectModel!.alternativeDataSource;
              _controller.setDataSource(
                  offset: _controller.typeDiplay == 1 ? -1 : 0);
              carregarDados();
            });
          });
          return new Center(child: new RefreshProgressIndicator());
        }
        return FailWidget(
          'Houve uma falha ao recuperar os dados',
          error: _controller.error,
        );
      }
      //_gerarLista((snapshot.data as ResponseData).data);
      return Observer(builder: (_) {
        if (_controller.showList.isEmpty == true)
          return _controller.selectModel?.buildEmptyList?.call() ??
              Center(child: new Text('Nenhum registro encontrado'));
        else {
          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    _controller.reloadData();
                  },
                  key: _refreshIndicatorKey,
                  child: NotificationListener<ScrollNotification>(
                      onNotification: (ScrollNotification scrollInfo) {
                        /// não é necessário nenhuma ação caso não suporte paginação, pois os dados já estaram completos na tela
                        if (_controller.actualDataSource!.supportPaginate) {
                          if (scrollInfo is ScrollEndNotification &&
                              scrollInfo.metrics.extentAfter == 0) {
                            if (_controller.total == 0 ||
                                _controller.page *
                                        _controller.quantityItensPage <=
                                    _controller.total) {
                              if (_controller.searchText.isEmpty) {
                                _controller.page++;
                                _controller.setDataSource(loadMore: true);
                              } else {
                                _controller.page++;
                                _controller.setDataSourceSearch(loadMore: true);
                              }
                            } else {
                              _controller.loadingMore = false;
                            }
                          }
                        }
                        return true;
                      },
                      child: ListView.builder(
                          itemCount: _controller.showList.length,
                          itemBuilder: (context, index) {
                            return Observer(
                                builder: (_) => _getItemList(
                                    _controller.showList[index], index));
                          })),
                ),
              ),
              Observer(builder: (_) {
                if (_controller.loadingMore) {
                  return Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CircularProgressIndicator(),
                  );
                }
                return SizedBox();
              }),
              if (widget._selectModel!.listBottomBuilder != null)
                widget._selectModel!.listBottomBuilder!(CustomBottomBuilderArgs(
                    context,
                    _controller.actualFilters ??
                        _controller.buildFilterExpression(),
                    _controller.loaded,
                    _controller.actualDataSource,
                    _controller.list))
            ],
          );
        }
      });
    });
  }

  Widget _buildInlineSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller.filter,
        builder: (context, value, _) {
          return TextField(
            focusNode: _controller.focusNodeSearch,
            controller: _controller.filter,
            autofocus: false,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Pesquise...',
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _controller.searchText = '';
                        _controller.filter.clear();
                        _controller.filterChanged(reload: true);
                      },
                    )
                  : null,
            ),
            onChanged: (text) {
              _controller.filterChanged();
            },
            onSubmitted:
                _controller.selectModel!.dataSource.allowOnSubmittSearch
                    ? (_) {
                        _controller.onSubmittedSearch();
                      }
                    : null,
          );
        },
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      alignment: Alignment.topRight,
      constraints: BoxConstraints(maxWidth: 300),
      child: TextField(
        focusNode: _controller.focusNodeSearch,
        controller: _controller.filter,
        autofocus: true,
        decoration: new InputDecoration(
            prefixIcon: new Icon(Icons.search), hintText: 'Pesquise...'),
        onChanged: (text) {
          _controller.filterChanged();
        },
        onSubmitted:
            _controller.selectModel!.dataSource.allowOnSubmittSearch
                ? (_) {
                    _controller.onSubmittedSearch();
                  }
                : null,
      ),
    );
  }

  void _searchPressed() {
    if (_controller.searchIcon.icon == Icons.search &&
        _controller.typeDiplay == 1) {
      _controller.searchIcon = Icon(Icons.close);
    } else {
      _controller.focusNodeSearch.unfocus();
      _controller.searchIcon = new Icon(Icons.search);
      _controller.appBarTitle = new Text(widget._selectModel!.title);
      if (_controller.filter.text.isNotEmpty ||
          _controller.searchText.isNotEmpty) {
        _controller.searchText = '';
        _controller.filter.clear();
        _controller.filterChanged(reload: true);
      }
    }
  }

  Widget _getItemList(ItemSelect itemSelect, int index) {
    if (widget._selectModel!.showInCards != true) {
      return new Padding(
          padding: EdgeInsets.only(left: 4, right: 4),
          child: ListTile(
            leading: widget._selectModel!.typeSelect == TypeSelect.MULTIPLE
                ? Checkbox(
                    onChanged: (newValue) {
                      _controller.updateSelectItem(
                          itemSelect, newValue ?? true);
                    },
                    value: itemSelect.isSelected)
                : null,
            title: _getLinha(
                    itemSelect.strings.entries.first, itemSelect.object) ??
                SizedBox(),
            subtitle: (itemSelect.strings.length > 1)
                ? _getLinha(
                    itemSelect.strings.entries.toList()[1], itemSelect.object)
                : null,
            onTap: () async {
              UtilsWidget.cbOnTap(context, itemSelect, index, _controller);
            },
            onLongPress: () {
              UtilsWidget.tratarOnLongPres(
                  context, itemSelect, index, _controller);
            },
          ));
    } else {
      return Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            UtilsWidget.cbOnTap(context, itemSelect, index, _controller);
          },
          onLongPress: () {
            UtilsWidget.tratarOnLongPres(
                context, itemSelect, index, _controller);
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: widget._selectModel!.typeSelect == TypeSelect.MULTIPLE
                ? Row(
                    children: [
                      Checkbox(
                        onChanged: (newValue) {
                          _controller.updateSelectItem(
                              itemSelect, newValue ?? true);
                        },
                        value: itemSelect.isSelected,
                      ),
                      SizedBox(
                        width: 8,
                      ),
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children:
                            _getTexts(itemSelect.strings, itemSelect.object),
                      )),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _getTexts(itemSelect.strings, itemSelect.object),
                  ),
          ),
        ),
      );
    }
  }

  Widget? _getLinha(MapEntry item, Map? map) {
    Line? linha = widget._selectModel!.lines
        .firstWhereOrNull((linha) => linha.key == item.key);
    if (linha == null) {
      return null;
    }
    dynamic valor = (item.value == null || item.value.toString().isEmpty)
        ? (linha.defaultValue != null ? linha.defaultValue!(map) : item.value)
        : item.value;
    ObjFormatData objFormatData = ObjFormatData(data: valor, map: map);

    if (linha.formatData != null) {
      valor = linha.formatData!.formatData(objFormatData);
    } else if (linha.typeData is TDDateTimestamp && linha.customLine == null) {
      try {
        valor = DateTime.fromMillisecondsSinceEpoch(int.tryParse(valor)!)
            .string((linha.typeData as TDDateTimestamp).outputFormat);
        if (linha.enclosure == null) {
          linha.enclosure = '${linha.name}: ???';
        }
      } catch (_) {}
    }

    if ((linha.enclosure != null || linha.customLine != null)) {
      if (linha.customLine != null) {
        return linha.customLine!(CustomLineData(
            data: map, typeScreen: _controller.typeDiplay));
      }
      return Text(linha.enclosure!.replaceAll('???', valor?.toString() ?? ''),
          style: linha.textStyle?.call(objFormatData) ??
              _controller.selectModel!.theme.defaultTextStyle);
    } else {
      if ((valor == null || valor.toString().isEmpty) &&
          linha.showSizedBoxWhenEmpty == true) {
        return SizedBox();
      }
      return Text(valor?.toString() ?? '',
          style: linha.textStyle?.call(objFormatData) ??
              _controller.selectModel!.theme.defaultTextStyle);
    }
  }

  List<Widget> _getTexts(Map<String, dynamic> map, Map? object) {
    List<Widget> widgets = [];
    for (var item in map.entries) {
      Widget? widget = _getLinha(item, object);
      if (widget != null) {
        widgets.add(widget);
      }
    }
    return widgets;
  }

  Widget? _getMenuButton() {
    if (widget._showBackButton) {
      return IconButton(
        icon: UtilsPlatform.isIOS || UtilsPlatform.isMacos
            ? Icon(Icons.arrow_back_ios)
            : Icon(Icons.arrow_back),
        onPressed: () {
          Navigator.of(context).pop();
        },
      );
    } else
      return null;
  }

  List<Widget> _getFloatingActionButtons() {
    List<Widget> widgets = [];
    if (!(widget._selectModel!.buttons?.isEmpty ?? true)) {
      for (ActionSelectBase action in widget._selectModel!.buttons!) {
        if ((action.buttonPosition ??
                    widget._selectModel!.theme.defaultButtonPosition)
                .call((_controller.typeDiplay)) ==
            ButtonPosition.BOTTOM) {
          widgets.add(action.build(ButtonPosition.BOTTOM, () {
            UtilsWidget.onAction(
                context,
                null,
                null,
                action as ActionSelect,
                _controller.data,
                _controller.reloadData,
                _controller.actualDataSource);
          }));
        }
      }
    }
    widgets = widgets.reversed.toList();
    return widgets;
  }

  void carregarDados() async {
    if (!_controller.loaded) {
      final Map? args =
          ModalRoute.of(context)!.settings.arguments as Map<dynamic, dynamic>?;
      if (args?.containsKey('data') ?? false) {
        if (widget.data == null) {
          widget.data = Map();
        }
        widget.data!.addAll(args!['data']);
      }
      _controller.data = widget.data;
      _controller.actualDataSource = widget._selectModel!.dataSource;
      _controller.setDataSource(offset: _controller.typeDiplay == 1 ? -1 : 0);
      _controller.loaded = true;
    }
  }

  void showDialogSorts(BuildContext context) {
    showDialog(
        context: context,
        builder: (alertContext) => AlertDialog(
              title: Text('Ordenar por'),
              content: SingleChildScrollView(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _controller.selectModel!.lines
                        .where((element) => element.enableSorting)
                        .map((e) => ListTile(
                              onTap: () {
                                EnumTypeSort typeSort = EnumTypeSort.ASC;
                                if (_controller.itemSort != null &&
                                    _controller.itemSort!.line!.key == e.key) {
                                  if (_controller.itemSort!.typeSort ==
                                      EnumTypeSort.ASC) {
                                    typeSort = EnumTypeSort.DESC;
                                  }
                                }
                                _controller.itemSort = ItemSort(
                                    indexLine: _controller.selectModel!.lines
                                        .indexWhere(
                                            (element) => element.key == e.key),
                                    line: e,
                                    typeSort: typeSort);

                                _controller.updateSortCollumn();
                                Navigator.pop(alertContext);
                              },
                              title: Text(e.name ?? e.key),
                              leading: _controller.itemSort?.line?.key == e.key
                                  ? (_controller.itemSort!.typeSort ==
                                          EnumTypeSort.ASC
                                      ? Icon(Icons.arrow_upward)
                                      : Icon(Icons.arrow_downward))
                                  : null,
                            ))
                        .toList()),
              ),
            ));
  }
}
