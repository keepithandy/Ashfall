"""Synthetic controls for source inventory and raw-frame regression comparison."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"tools"/"performance"))
from inventory import scene_counts, callback_locations
from compare import metrics, compare

class PerformanceTools(unittest.TestCase):
    def test_scene_counts(self):
        scene='[node name="Root" type="Node3D"]\n[node name="Mesh" type="MeshInstance3D" parent="."]\n[node name="Packed" parent="." instance=ExtResource("1")]\n'
        self.assertEqual(scene_counts(scene)["nodes"],{"Node3D":1,"MeshInstance3D":1,"PackedSceneInstance":1})

    def test_callbacks(self):
        source='func _process(delta):\n    load("foo")\nfunc other():\n    duplicate()\n'
        result=callback_locations(source)
        self.assertEqual(len(result),1)
        self.assertEqual(result[0]["direct_calls_to_review"][0]["line"],2)
        self.assertEqual(len(result[0]["direct_calls_to_review"]),1)

    def test_metrics(self):
        values=metrics([10.0]*99+[60.0])
        self.assertEqual(values["p95"],10.0)
        self.assertEqual(values["hitches"],1)
        self.assertAlmostEqual(values["one_percent_low"],1000/60)
        with self.assertRaises(ValueError):
            metrics([float("nan")]*100)

    def test_comparison(self):
        def receipt(revision,ms,settings=None):
            sample={"route":{"flashlight":False},"metrics":metrics([ms]*100)}
            return {"revision":revision},[(settings or {"gpu":"same"},{"road":sample}) for _ in range(3)]
        self.assertFalse(compare(receipt("a",10),receipt("b",10.5))["regression"])
        self.assertTrue(compare(receipt("a",10),receipt("b",12))["regression"])
        with self.assertRaises(ValueError):
            compare(receipt("a",10),receipt("b",10,{"gpu":"different"}))
        self.assertFalse(compare(receipt("a",10),receipt("b",10))["acceptance"])

if __name__=="__main__":
    unittest.main()
