import 'package:drift/drift.dart';

class Users extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  IntColumn get active => int()();
  TextColumn get telephone => text().nullable()();
}

class Products extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  RealColumn get price => real()();
  IntColumn get stock => int()();
}

class Usuarios extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get nombre => text()();
  TextColumn get correo => text().nullable()();
  TextColumn get creado_en => text().nullable()();
  IntColumn get esta_activo => int()();
}

class UsersB extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  IntColumn get active => int()();
  TextColumn get telephone => text().nullable()();
}

class UsersC extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  IntColumn get active => int()();
  TextColumn get telephone => text().nullable()();
}

class UsersD extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  IntColumn get active => int()();
  TextColumn get telephone => text().nullable()();
}

class UservsE extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  IntColumn get active => int()();
  TextColumn get telephone => text().nullable()();
}

class UsuariosB extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get nombre => text()();
  TextColumn get correo => text().nullable()();
  TextColumn get creado_en => text().nullable()();
  IntColumn get esta_activo => int()();
}

class UsuariosD extends Table {
  IntColumn get id => int().autoIncrement()();
  TextColumn get nombre => text()();
  TextColumn get correo => text().nullable()();
  TextColumn get creado_en => text().nullable()();
  IntColumn get esta_activo => int()();
}

Future<void> seedTestSchemaDatabase(GeneratedDatabase db) async {
  await db.batch((batch) {
    batch.execute('INSERT INTO users ("id", "name", "email", "active", "telephone") VALUES (1, 'Nuevo Usuario', 'nuevo@email.com', 1, '0000000000');');
    batch.execute('INSERT INTO users ("id", "name", "email", "active", "telephone") VALUES (2, 'Juan Pérez', 'juan@email.com', 1, '0000000000');');
    batch.execute('INSERT INTO products ("id", "name", "description", "price", "stock") VALUES (1, 'Nuevo Producto', NULL, 29.99, 5);');
    batch.execute('INSERT INTO usuarios ("id", "nombre", "correo", "creado_en", "esta_activo") VALUES (1, 'María Ruiz', 'maria@example.com', '2025-10-16 09:12:44', 0);');
    batch.execute('INSERT INTO usuarios ("id", "nombre", "correo", "creado_en", "esta_activo") VALUES (2, 'María Ruiz', 'maria@example.com', NULL, 0);');
    batch.execute('INSERT INTO usuarios ("id", "nombre", "correo", "creado_en", "esta_activo") VALUES (3, 'María Ruiz', 'maria@example.com', NULL, 0);');
    batch.execute('INSERT INTO usuarios ("id", "nombre", "correo", "creado_en", "esta_activo") VALUES (4, 'María Ruiz', 'maria@example.com', NULL, 0);');
    batch.execute('INSERT INTO usuarios ("id", "nombre", "correo", "creado_en", "esta_activo") VALUES (5, 'María Ruiz', 'maria@example.com', NULL, 0);');
    batch.execute('INSERT INTO usuarios ("id", "nombre", "correo", "creado_en", "esta_activo") VALUES (6, 'María Ruiz', 'maria@example.com', NULL, 0);');
  });
}


MigrationStrategy buildTestSchemaDatabaseMigration(GeneratedDatabase db) {
  return MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedTestSchemaDatabase(db);
    },
    onUpgrade: (m, from, to) async {
      await m.createAll();
      await seedTestSchemaDatabase(db);
    },
  );
}

// Usage:
// @override
// MigrationStrategy get migration => buildTestSchemaDatabaseMigration(this);

