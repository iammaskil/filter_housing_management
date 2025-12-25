class EstateAddModel {
  final String estateName;
   bool selected;
  final String estateId;
  EstateAddModel({
    required this.estateName,
    required this.selected,
    required this.estateId,
  });
}

List<EstateAddModel> estateAdsList = [
  EstateAddModel(estateName: 'Divine Estate', selected: false, estateId: '1'),
  EstateAddModel(estateName: 'David Estate', selected: false, estateId: '1'),
  EstateAddModel(estateName: 'Solomon Estate', selected: false, estateId: '1'),
  EstateAddModel(estateName: 'Flutter Estate', selected: false, estateId: '1'),
];
