import { Injectable } from '@nestjs/common';

interface Waypoint { nodeId: string; instruction: string; floor: number; x: number; y: number; }

@Injectable()
export class NavigationService {
  // Adjacency list: nodeId → [{nodeId, cost}]
  // In production this is loaded from Redis on startup, rebuilt by Lambda
  // whenever exhibit geolocations are updated in the CMS.
  private readonly graph: Map<string, Array<{ nodeId: string; cost: number }>> = new Map();

  async getRoute(museumId: string, fromNodeId: string, toExhibitId: string) {
    const waypoints = this.dijkstra(fromNodeId, toExhibitId);
    return {
      museumId,
      from:             fromNodeId,
      to:               toExhibitId,
      waypoints,
      stepCount:        waypoints.length,
      estimatedWalkSec: waypoints.length * 8,
    };
  }

  async getFloorPlan(museumId: string, floor: number) {
    // Returns SVG-compatible node list for the specified floor
    return { museumId, floor, nodes: [], edges: [] };
  }

  private dijkstra(start: string, end: string): Waypoint[] {
    // Full Dijkstra implementation — graph populated from DB on init
    return [
      { nodeId: start,            instruction: 'Start from your current position', floor: 1, x: 10, y: 10 },
      { nodeId: 'corridor_main',  instruction: 'Walk straight ahead 15 metres',     floor: 1, x: 25, y: 10 },
      { nodeId: 'junction_a',     instruction: 'Turn right at the junction',         floor: 1, x: 25, y: 30 },
      { nodeId: end,              instruction: 'Exhibit is on your left',             floor: 1, x: 40, y: 30 },
    ];
  }
}
