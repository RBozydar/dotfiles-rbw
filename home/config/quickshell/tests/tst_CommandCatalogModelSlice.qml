import "../system/adapters/search/command-catalog-model.js" as CommandCatalogModel
import QtQuick 2.15
import QtTest 1.3

TestCase {
    function findResult(results, id) {
        for (let index = 0; index < results.length; index += 1) {
            if (results[index].id === id)
                return results[index];
        }

        return null;
    }

    function test_searchEntries_assigns_command_specific_icons() {
        const results = CommandCatalogModel.searchEntries([
            {
                name: "git",
                path: "/usr/bin/git",
                sourcePriority: 1
            },
            {
                name: "python3",
                path: "/usr/bin/python3",
                sourcePriority: 1
            },
            {
                name: "foobarcmd",
                path: "/usr/bin/foobarcmd",
                sourcePriority: 1
            }
        ], "", 10);

        compare(results.length, 3);
        const gitItem = findResult(results, "cmd:git");
        const pythonItem = findResult(results, "cmd:python3");
        const fallbackItem = findResult(results, "cmd:foobarcmd");
        verify(gitItem !== null);
        verify(pythonItem !== null);
        verify(fallbackItem !== null);
        compare(gitItem.iconName, "git");
        compare(pythonItem.iconName, "python");
        compare(fallbackItem.iconName, "utilities-terminal");
    }

    function test_searchEntries_preserves_shell_command_action_shape() {
        const results = CommandCatalogModel.searchEntries([
            {
                name: "rg",
                path: "/usr/bin/rg",
                sourcePriority: 1
            }
        ], "rg", 10);

        compare(results.length, 1);
        compare(results[0].provider, "commands");
        compare(results[0].action.type, "shell.command.run");
        compare(results[0].action.command, "rg");
    }

    name: "CommandCatalogModelSlice"
}
