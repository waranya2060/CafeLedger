/// <reference path="../pb_data/types.d.ts" />
migrate((app) => {
  const collection = app.findCollectionByNameOrId("pbc_3107173924")

  // update collection data
  unmarshal({
    "createRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "deleteRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "listRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "name": "menu_items",
    "updateRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\"",
    "viewRule": "@request.auth.id != \"\" && @request.auth.collectionName = \"employees\""
  }, collection)

  // remove field
  collection.fields.removeById("bool2618758466")

  // update field
  collection.fields.addAt(5, new Field({
    "hidden": false,
    "id": "number3632866850",
    "max": 5,
    "min": 0,
    "name": "active",
    "onlyInt": false,
    "presentable": false,
    "required": false,
    "system": false,
    "type": "number"
  }))

  return app.save(collection)
}, (app) => {
  const collection = app.findCollectionByNameOrId("pbc_3107173924")

  // update collection data
  unmarshal({
    "createRule": "",
    "deleteRule": "",
    "listRule": "",
    "name": "menus",
    "updateRule": "",
    "viewRule": ""
  }, collection)

  // add field
  collection.fields.addAt(5, new Field({
    "hidden": false,
    "id": "bool2618758466",
    "name": "isAvailable",
    "presentable": false,
    "required": false,
    "system": false,
    "type": "bool"
  }))

  // update field
  collection.fields.addAt(6, new Field({
    "hidden": false,
    "id": "number3632866850",
    "max": 5,
    "min": 0,
    "name": "rating",
    "onlyInt": false,
    "presentable": false,
    "required": false,
    "system": false,
    "type": "number"
  }))

  return app.save(collection)
})
