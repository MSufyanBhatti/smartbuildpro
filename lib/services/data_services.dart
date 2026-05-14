import '../model/material.dart';
import '../model/project.dart';


class DataService {

  static List<Project> projects = [];

  static Map<String, List<MaterialItem>> projectMaterials = {};

  // Add Project
  static void addProject(Project project) {
    projects.add(project);
  }

  // Add Material
  static void addMaterial(String projectId, MaterialItem material) {
    projectMaterials.putIfAbsent(projectId, () => []);
    projectMaterials[projectId]!.add(material);
  }}
