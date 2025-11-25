import 'package:flutter/material.dart';

class WeeklyMenuScreen extends StatelessWidget {
  const WeeklyMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: true,
        title: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Image.network(
                'https://res.cloudinary.com/dshjm6hcx/image/upload/v1759626645/images-removebg-preview_1_diabat.png',
                height: 40,
              ),
            ),
            Align(
              alignment: Alignment.center,
              child: const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: Text(
                  'Weekly Menu',
                  style: TextStyle(
                    color: Color(0xff003d5c),
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(20.0),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xff003d5c), width: 1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(
                const Color(0xff003d5c).withOpacity(0.1),
              ),
              dataRowColor: MaterialStateProperty.resolveWith<Color>((
                Set<MaterialState> states,
              ) {
                if (states.contains(MaterialState.selected)) {
                  return const Color(0xff003d5c).withOpacity(0.08);
                }
                return Colors.white;
              }),
              dividerThickness: 1,
              columns: const [
                DataColumn(
                  label: Text(
                    'Day',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xff003d5c),
                      fontSize: 16,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Breakfast',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xff003d5c),
                      fontSize: 16,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Lunch',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xff003d5c),
                      fontSize: 16,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Dinner',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xff003d5c),
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
              rows: const [
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Monday',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text('Aloo Paratha\nChai, Dahi')),
                    DataCell(Text('Rajma, Rice\nRoti, Salad')),
                    DataCell(Text('Dal, Mix Veg\nRice, Salad')),
                  ],
                ),
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Tuesday',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text('Poha\nChai, Fruits')),
                    DataCell(Text('Chole, Rice\nRoti, Salad')),
                    DataCell(Text('Paneer, Roti\nRice, Salad')),
                  ],
                ),
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Wednesday',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text('Upma\nChutney, Chai')),
                    DataCell(Text('Kadhi, Rice\nRoti, Salad')),
                    DataCell(Text('Aloo Gobi\nRoti, Rice, Salad')),
                  ],
                ),
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Thursday',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text('Idli, Sambar\nChutney')),
                    DataCell(Text('Dal Makhani\nRice, Roti, Salad')),
                    DataCell(Text('Bhindi, Roti\nRice, Salad')),
                  ],
                ),
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Friday',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text('Paratha\nChai, Curd')),
                    DataCell(Text('Sambar, Rice\nRoti, Salad')),
                    DataCell(Text('Chana Masala\nRoti, Rice, Salad')),
                  ],
                ),
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Saturday',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text('Dosa, Sambar\nChutney')),
                    DataCell(Text('Baingan Bharta\nRice, Roti, Salad')),
                    DataCell(Text('Matar Paneer\nRoti, Rice, Salad')),
                  ],
                ),
                DataRow(
                  cells: [
                    DataCell(
                      Text(
                        'Sunday',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    DataCell(Text('Chole Bhature\nChai, Fruits')),
                    DataCell(Text('Dal Fry, Rice\nRoti, Salad')),
                    DataCell(Text('Kofta, Roti\nRice, Salad')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
