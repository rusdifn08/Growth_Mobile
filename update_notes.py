import re

# Update notes_grid.dart
grid_path = 'lib/features/notes/presentation/widgets/organisms/notes_grid.dart'
with open(grid_path, 'r', encoding='utf-8') as f:
    grid = f.read()

grid = grid.replace('final bool isGrid;', 'final bool isGrid;\n  final Function(String)? onNoteTap;')
grid = grid.replace('this.isGrid = true});', 'this.isGrid = true, this.onNoteTap});')
grid = grid.replace('onTap: () {},', "onTap: () { if (onNoteTap != null) onNoteTap!(note['id']); },")

with open(grid_path, 'w', encoding='utf-8') as f:
    f.write(grid)

# Update notes_page.dart
page_path = 'lib/features/notes/presentation/pages/notes_page.dart'
with open(page_path, 'r', encoding='utf-8') as f:
    page = f.read()

page = page.replace("import '../widgets/organisms/notes_grid.dart';", "import '../widgets/organisms/notes_grid.dart';\nimport 'note_detail_page.dart';")

page = page.replace('''                      notes: notes.map((n) => {
                        'title': n.title,
                        'content': n.content,
                        'date': n.date,
                        'tag': n.tag,
                        'color': n.color.value,
                        'deadline': n.deadline,
                      }).toList(),''', '''                      notes: notes.map((n) => {
                        'id': n.id,
                        'title': n.title,
                        'content': n.content,
                        'date': n.date,
                        'tag': n.tag,
                        'color': n.color.value,
                        'deadline': n.deadline,
                      }).toList(),
                      onNoteTap: (id) {
                        final note = notes.firstWhere((n) => n.id == id);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => NoteDetailPage(note: note)));
                      },''')

with open(page_path, 'w', encoding='utf-8') as f:
    f.write(page)

print('Notes UI updated')
